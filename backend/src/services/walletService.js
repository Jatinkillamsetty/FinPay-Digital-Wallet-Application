'use strict';

const db = require('../db/pool');
const realtimeHub = require('./realtimeHub');
const { mapWallet } = require('./authService');
const { notFound, forbidden, unprocessable } = require('../utils/errors');
const { generateReferenceCode, formatMinor } = require('../utils/money');

function createWalletService(deps = { db, realtimeHub }) {
  const store = deps.db;
  const hub = deps.realtimeHub;

  async function getWalletByUserId(userId) {
    const { rows } = await store.query(
      `SELECT id, user_id, currency, balance_minor, daily_limit_minor, single_limit_minor, is_frozen, version, updated_at
       FROM wallets WHERE user_id = $1`,
      [userId]
    );
    if (!rows[0]) throw notFound('Wallet not found.');
    return mapWallet(rows[0]);
  }

  async function topup(userId, { amountMinor, source, idempotencyKey }) {
    const result = await store.withTransaction(async (client) => {
      if (idempotencyKey) {
        const dup = await client.query(
          'SELECT id, reference_code, amount_minor, status, created_at FROM transactions WHERE idempotency_key = $1',
          [idempotencyKey]
        );
        if (dup.rows[0]) {
          const w = await client.query('SELECT * FROM wallets WHERE user_id = $1', [userId]);
          return { wallet: mapWallet(w.rows[0]), transaction: dup.rows[0], idempotentReplay: true };
        }
      }

      const walletRes = await client.query(
        'SELECT * FROM wallets WHERE user_id = $1 FOR UPDATE',
        [userId]
      );
      const wallet = walletRes.rows[0];
      if (!wallet) throw notFound('Wallet not found.');
      if (wallet.is_frozen) {
        throw forbidden('Your wallet is currently frozen. Unfreeze it to add funds.', 'WALLET_FROZEN');
      }

      const updatedRes = await client.query(
        `UPDATE wallets
         SET balance_minor = balance_minor + $1, version = version + 1, updated_at = NOW()
         WHERE id = $2
         RETURNING *`,
        [amountMinor, wallet.id]
      );
      const updatedWallet = updatedRes.rows[0];
      const refCode = generateReferenceCode('TOP');

      const txRes = await client.query(
        `INSERT INTO transactions
         (reference_code, idempotency_key, type, status, receiver_wallet_id, amount_minor, fee_minor, currency, category, note, counterparty_name)
         VALUES ($1, $2, 'topup', 'completed', $3, $4, 0, $5, 'topup', $6, $7)
         RETURNING id, reference_code, type, status, amount_minor, fee_minor, currency, category, note, counterparty_name, created_at`,
        [refCode, idempotencyKey || null, wallet.id, amountMinor, wallet.currency, `Added via ${source}`, source]
      );

      await client.query(
        `INSERT INTO ledger_entries (transaction_id, wallet_id, direction, amount_minor, balance_after, account_code)
         VALUES ($1, $2, 'credit', $3, $4, 'user_wallet')`,
        [txRes.rows[0].id, wallet.id, amountMinor, updatedWallet.balance_minor]
      );

      await client.query(
        `INSERT INTO notifications (user_id, title, body, kind)
         VALUES ($1, 'Funds added', $2, 'transfer_in')`,
        [userId, `${formatMinor(amountMinor, wallet.currency)} was added from ${source}.`]
      );

      return { wallet: mapWallet(updatedWallet), transaction: txRes.rows[0], idempotentReplay: false };
    });

    if (!result.idempotentReplay) {
      hub.emitBalanceUpdate(userId, result.wallet, 'topup');
    }
    return result;
  }

  async function withdraw(userId, { amountMinor, destination, idempotencyKey }) {
    const result = await store.withTransaction(async (client) => {
      if (idempotencyKey) {
        const dup = await client.query(
          'SELECT id, reference_code, amount_minor, status, created_at FROM transactions WHERE idempotency_key = $1',
          [idempotencyKey]
        );
        if (dup.rows[0]) {
          const w = await client.query('SELECT * FROM wallets WHERE user_id = $1', [userId]);
          return { wallet: mapWallet(w.rows[0]), transaction: dup.rows[0], idempotentReplay: true };
        }
      }

      const walletRes = await client.query(
        'SELECT * FROM wallets WHERE user_id = $1 FOR UPDATE',
        [userId]
      );
      const wallet = walletRes.rows[0];
      if (!wallet) throw notFound('Wallet not found.');
      if (wallet.is_frozen) {
        throw forbidden('Your wallet is frozen. Unfreeze it to withdraw funds.', 'WALLET_FROZEN');
      }
      if (Number(wallet.balance_minor) < amountMinor) {
        throw unprocessable('Insufficient wallet balance for this withdrawal.', 'INSUFFICIENT_FUNDS');
      }

      const updatedRes = await client.query(
        `UPDATE wallets
         SET balance_minor = balance_minor - $1, version = version + 1, updated_at = NOW()
         WHERE id = $2
         RETURNING *`,
        [amountMinor, wallet.id]
      );
      const updatedWallet = updatedRes.rows[0];
      const refCode = generateReferenceCode('WDR');

      const txRes = await client.query(
        `INSERT INTO transactions
         (reference_code, idempotency_key, type, status, sender_wallet_id, amount_minor, fee_minor, currency, category, note, counterparty_name)
         VALUES ($1, $2, 'withdrawal', 'completed', $3, $4, 0, $5, 'withdrawal', $6, $7)
         RETURNING id, reference_code, type, status, amount_minor, fee_minor, currency, category, note, counterparty_name, created_at`,
        [refCode, idempotencyKey || null, wallet.id, amountMinor, wallet.currency, `Withdrawal to ${destination}`, destination]
      );

      await client.query(
        `INSERT INTO ledger_entries (transaction_id, wallet_id, direction, amount_minor, balance_after, account_code)
         VALUES ($1, $2, 'debit', $3, $4, 'user_wallet')`,
        [txRes.rows[0].id, wallet.id, amountMinor, updatedWallet.balance_minor]
      );

      return { wallet: mapWallet(updatedWallet), transaction: txRes.rows[0], idempotentReplay: false };
    });

    if (!result.idempotentReplay) {
      hub.emitBalanceUpdate(userId, result.wallet, 'withdrawal');
    }
    return result;
  }

  async function updateLimits(userId, { dailyLimitMinor, singleLimitMinor }) {
    const wallet = await getWalletByUserId(userId);
    const nextDaily = dailyLimitMinor ?? wallet.dailyLimitMinor;
    const nextSingle = singleLimitMinor ?? wallet.singleLimitMinor;
    if (nextSingle > nextDaily) {
      throw unprocessable('Single transaction limit cannot exceed daily limit.', 'INVALID_LIMITS');
    }
    const { rows } = await store.query(
      `UPDATE wallets
       SET daily_limit_minor = $1, single_limit_minor = $2, updated_at = NOW()
       WHERE user_id = $3
       RETURNING *`,
      [nextDaily, nextSingle, userId]
    );
    return mapWallet(rows[0]);
  }

  async function setFrozen(userId, isFrozen) {
    const { rows } = await store.query(
      `UPDATE wallets SET is_frozen = $1, updated_at = NOW() WHERE user_id = $2 RETURNING *`,
      [isFrozen, userId]
    );
    if (!rows[0]) throw notFound('Wallet not found.');
    const wallet = mapWallet(rows[0]);
    hub.emitToUser(userId, 'wallet_status_changed', { isFrozen: wallet.isFrozen });
    return wallet;
  }

  return { getWalletByUserId, topup, withdraw, updateLimits, setFrozen };
}

module.exports = {
  ...createWalletService(),
  createWalletService,
};
