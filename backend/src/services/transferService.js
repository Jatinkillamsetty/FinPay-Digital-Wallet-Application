'use strict';

const db = require('../db/pool');
const env = require('../config/env');
const realtimeHub = require('./realtimeHub');
const { mapWallet } = require('./authService');
const {
  badRequest,
  forbidden,
  notFound,
  unprocessable,
} = require('../utils/errors');
const {
  generateReferenceCode,
  calculateFeeMinor,
  formatMinor,
} = require('../utils/money');

function createTransferService(deps = { db, realtimeHub }) {
  const store = deps.db;
  const hub = deps.realtimeHub;

  async function findRecipient(clientOrPool, identifier) {
    const cleaned = identifier.replace(/^@/, '').trim();
    const { rows } = await clientOrPool.query(
      `SELECT u.id, u.full_name, u.email, u.finpay_handle, u.avatar_color, w.id AS wallet_id, w.currency, w.is_frozen
       FROM users u
       JOIN wallets w ON w.user_id = u.id
       WHERE (LOWER(u.finpay_handle) = LOWER($1) OR LOWER(u.email) = LOWER($1) OR u.phone = $1)
         AND u.is_active = TRUE
       LIMIT 1`,
      [cleaned]
    );
    return rows[0] || null;
  }

  async function searchRecipients(currentUserId, queryText = '') {
    const q = `%${queryText.trim().replace(/^@/, '')}%`;
    const { rows } = await store.query(
      `SELECT id, full_name, finpay_handle, avatar_color, kyc_tier
       FROM users
       WHERE id <> $1 AND is_active = TRUE
         AND (LOWER(full_name) LIKE LOWER($2) OR LOWER(finpay_handle) LIKE LOWER($2) OR LOWER(email) LIKE LOWER($2))
       ORDER BY full_name ASC
       LIMIT 12`,
      [currentUserId, q]
    );
    return rows.map((r) => ({
      id: r.id,
      fullName: r.full_name,
      handle: r.finpay_handle,
      avatarColor: r.avatar_color,
      kycTier: r.kyc_tier,
    }));
  }

  async function getQuote(senderUserId, { recipientHandle, amountMinor }) {
    const recipient = await findRecipient(store, recipientHandle);
    if (!recipient) {
      throw notFound('Recipient not found. Check the @handle, email, or phone number.', 'RECIPIENT_NOT_FOUND');
    }
    if (recipient.id === senderUserId) {
      throw badRequest('You cannot transfer funds to your own wallet.', 'SELF_TRANSFER_NOT_ALLOWED');
    }
    const feeMinor = calculateFeeMinor(amountMinor, env.transferFeeBps);
    const totalDebitMinor = amountMinor + feeMinor;

    const senderRes = await store.query(
      'SELECT balance_minor, currency, single_limit_minor, daily_limit_minor, is_frozen FROM wallets WHERE user_id = $1',
      [senderUserId]
    );
    const senderWallet = senderRes.rows[0];
    return {
      recipient: {
        id: recipient.id,
        fullName: recipient.full_name,
        handle: recipient.finpay_handle,
        avatarColor: recipient.avatar_color,
      },
      amountMinor,
      feeMinor,
      totalDebitMinor,
      currency: senderWallet?.currency || 'INR',
      canProceed:
        Boolean(senderWallet) &&
        !senderWallet.is_frozen &&
        !recipient.is_frozen &&
        Number(senderWallet.balance_minor) >= totalDebitMinor &&
        amountMinor <= Number(senderWallet.single_limit_minor),
      estimatedArrival: 'Instant (under 2 seconds)',
    };
  }

  async function executeTransfer(
    senderUserId,
    { recipientHandle, amountMinor, category = 'transfer', note = '', idempotencyKey },
    txType = 'transfer'
  ) {
    const feeMinor = calculateFeeMinor(amountMinor, env.transferFeeBps);
    const totalDebitMinor = amountMinor + feeMinor;

    const result = await store.withTransaction(async (client) => {
      // 1. Idempotency replay protection
      if (idempotencyKey) {
        const existing = await client.query(
          'SELECT * FROM transactions WHERE idempotency_key = $1',
          [idempotencyKey]
        );
        if (existing.rows[0]) {
          const senderWalletRes = await client.query(
            'SELECT * FROM wallets WHERE user_id = $1',
            [senderUserId]
          );
          return {
            transaction: existing.rows[0],
            senderWallet: mapWallet(senderWalletRes.rows[0]),
            idempotentReplay: true,
          };
        }
      }

      // 2. Resolve recipient
      const recipient = await findRecipient(client, recipientHandle);
      if (!recipient) {
        throw notFound('Recipient account not found.', 'RECIPIENT_NOT_FOUND');
      }
      if (recipient.id === senderUserId) {
        throw badRequest('You cannot send money to yourself.', 'SELF_TRANSFER_NOT_ALLOWED');
      }

      const senderWalletLookup = await client.query(
        `SELECT w.*, u.full_name AS owner_name, u.finpay_handle AS owner_handle
         FROM wallets w JOIN users u ON u.id = w.user_id
         WHERE w.user_id = $1`,
        [senderUserId]
      );
      if (!senderWalletLookup.rows[0]) {
        throw notFound('Sender wallet not found.');
      }

      const senderWalletId = senderWalletLookup.rows[0].id;
      const receiverWalletId = recipient.wallet_id;

      // 3. Deadlock-free deterministic row locking (ascending wallet UUID order)
      const lockedRes = await client.query(
        `SELECT * FROM wallets WHERE id = ANY($1::uuid[]) ORDER BY id ASC FOR UPDATE`,
        [[senderWalletId, receiverWalletId]]
      );
      const lockedById = new Map(lockedRes.rows.map((w) => [w.id, w]));
      const senderWallet = lockedById.get(senderWalletId);
      const receiverWallet = lockedById.get(receiverWalletId);

      if (senderWallet.is_frozen) {
        throw forbidden('Your wallet is frozen. Unfreeze it before transferring funds.', 'SENDER_WALLET_FROZEN');
      }
      if (receiverWallet.is_frozen) {
        throw forbidden('Recipient wallet cannot currently accept transfers.', 'RECEIVER_WALLET_FROZEN');
      }
      if (amountMinor > Number(senderWallet.single_limit_minor)) {
        throw unprocessable(
          `Transfer exceeds your single transaction limit of ${formatMinor(senderWallet.single_limit_minor, senderWallet.currency)}.`,
          'SINGLE_LIMIT_EXCEEDED'
        );
      }

      // Daily spend check
      const spentRes = await client.query(
        `SELECT COALESCE(SUM(amount_minor), 0)::bigint AS spent_today
         FROM transactions
         WHERE sender_wallet_id = $1
           AND status = 'completed'
           AND created_at >= DATE_TRUNC('day', NOW())`,
        [senderWalletId]
      );
      const spentToday = Number(spentRes.rows[0].spent_today);
      if (spentToday + amountMinor > Number(senderWallet.daily_limit_minor)) {
        throw unprocessable(
          `Transfer exceeds your daily limit of ${formatMinor(senderWallet.daily_limit_minor, senderWallet.currency)}.`,
          'DAILY_LIMIT_EXCEEDED'
        );
      }

      if (Number(senderWallet.balance_minor) < totalDebitMinor) {
        throw unprocessable('Insufficient wallet balance for this transfer.', 'INSUFFICIENT_FUNDS');
      }

      // 4. Atomic debit & credit
      const updatedSenderRes = await client.query(
        `UPDATE wallets
         SET balance_minor = balance_minor - $1, version = version + 1, updated_at = NOW()
         WHERE id = $2
         RETURNING *`,
        [totalDebitMinor, senderWalletId]
      );
      const updatedReceiverRes = await client.query(
        `UPDATE wallets
         SET balance_minor = balance_minor + $1, version = version + 1, updated_at = NOW()
         WHERE id = $2
         RETURNING *`,
        [amountMinor, receiverWalletId]
      );

      const updatedSender = updatedSenderRes.rows[0];
      const updatedReceiver = updatedReceiverRes.rows[0];
      const refCode = generateReferenceCode('FP');

      // 5. Transaction record + immutable double-entry ledger postings
      const txRes = await client.query(
        `INSERT INTO transactions
         (reference_code, idempotency_key, type, status, sender_wallet_id, receiver_wallet_id, amount_minor, fee_minor, currency, category, note, counterparty_name, metadata)
         VALUES ($1, $2, $3, 'completed', $4, $5, $6, $7, $8, $9, $10, $11, $12::jsonb)
         RETURNING id, reference_code, type, status, sender_wallet_id, receiver_wallet_id, amount_minor, fee_minor, currency, category, note, counterparty_name, created_at`,
        [
          refCode,
          idempotencyKey || null,
          txType,
          senderWalletId,
          receiverWalletId,
          amountMinor,
          feeMinor,
          senderWallet.currency,
          category,
          note,
          recipient.full_name,
          JSON.stringify({
            senderName: senderWalletLookup.rows[0].owner_name,
            senderHandle: senderWalletLookup.rows[0].owner_handle,
            recipientHandle: recipient.finpay_handle,
          }),
        ]
      );
      const transaction = txRes.rows[0];

      await client.query(
        `INSERT INTO ledger_entries (transaction_id, wallet_id, direction, amount_minor, balance_after, account_code)
         VALUES
         ($1, $2, 'debit', $3, $4, 'user_wallet'),
         ($1, $5, 'credit', $6, $7, 'user_wallet')`,
        [
          transaction.id,
          senderWalletId,
          totalDebitMinor,
          updatedSender.balance_minor,
          receiverWalletId,
          amountMinor,
          updatedReceiver.balance_minor,
        ]
      );

      // 6. Notifications for both sender and recipient
      await client.query(
        `INSERT INTO notifications (user_id, title, body, kind, metadata)
         VALUES
         ($1, 'Money sent', $2, 'transfer_out', $3::jsonb),
         ($4, 'Money received', $5, 'transfer_in', $3::jsonb)`,
        [
          senderUserId,
          `Sent ${formatMinor(amountMinor, senderWallet.currency)} to ${recipient.full_name}.`,
          JSON.stringify({ transactionId: transaction.id, referenceCode: refCode }),
          recipient.id,
          `${senderWalletLookup.rows[0].owner_name} sent you ${formatMinor(amountMinor, senderWallet.currency)}.`,
        ]
      );

      return {
        transaction: {
          id: transaction.id,
          referenceCode: transaction.reference_code,
          type: transaction.type,
          status: transaction.status,
          amountMinor: Number(transaction.amount_minor),
          feeMinor: Number(transaction.fee_minor),
          currency: transaction.currency,
          category: transaction.category,
          note: transaction.note,
          counterpartyName: recipient.full_name,
          counterpartyHandle: recipient.finpay_handle,
          createdAt: transaction.created_at,
        },
        senderWallet: mapWallet(updatedSender),
        receiverWallet: mapWallet(updatedReceiver),
        receiverUserId: recipient.id,
        idempotentReplay: false,
      };
    });

    if (!result.idempotentReplay) {
      hub.emitBalanceUpdate(senderUserId, result.senderWallet, 'transfer_out');
      hub.emitBalanceUpdate(result.receiverUserId, result.receiverWallet, 'transfer_in');
    }

    return {
      transaction: result.transaction,
      wallet: result.senderWallet,
      idempotentReplay: result.idempotentReplay,
    };
  }

  async function createPaymentRequest(requesterId, { payerHandle, amountMinor, note }) {
    const payer = await findRecipient(store, payerHandle);
    if (!payer) throw notFound('Payer account not found.', 'PAYER_NOT_FOUND');
    if (payer.id === requesterId) {
      throw badRequest('You cannot request money from yourself.', 'SELF_REQUEST_NOT_ALLOWED');
    }

    const reqUser = await store.query('SELECT full_name FROM users WHERE id = $1', [requesterId]);
    const { rows } = await store.query(
      `INSERT INTO payment_requests (requester_id, payer_id, amount_minor, currency, note)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING id, requester_id, payer_id, amount_minor, currency, note, status, created_at`,
      [requesterId, payer.id, amountMinor, payer.currency, note]
    );

    await store.query(
      `INSERT INTO notifications (user_id, title, body, kind, metadata)
       VALUES ($1, 'Money request', $2, 'request', $3::jsonb)`,
      [
        payer.id,
        `${reqUser.rows[0]?.full_name || 'Someone'} requested ${formatMinor(amountMinor, payer.currency)}${note ? ` for ${note}` : ''}.`,
        JSON.stringify({ requestId: rows[0].id }),
      ]
    );

    hub.emitToUser(payer.id, 'payment_request_received', {
      requestId: rows[0].id,
      amountMinor,
      note,
    });

    return rows[0];
  }

  async function listPaymentRequests(userId) {
    const { rows } = await store.query(
      `SELECT pr.id, pr.requester_id, pr.payer_id, pr.amount_minor, pr.currency, pr.note, pr.status, pr.created_at, pr.responded_at,
              ru.full_name AS requester_name, ru.finpay_handle AS requester_handle, ru.avatar_color AS requester_color,
              pu.full_name AS payer_name, pu.finpay_handle AS payer_handle, pu.avatar_color AS payer_color
       FROM payment_requests pr
       JOIN users ru ON ru.id = pr.requester_id
       JOIN users pu ON pu.id = pr.payer_id
       WHERE pr.requester_id = $1 OR pr.payer_id = $1
       ORDER BY pr.created_at DESC
       LIMIT 30`,
      [userId]
    );
    return rows.map((r) => ({
      id: r.id,
      direction: r.payer_id === userId ? 'incoming' : 'outgoing',
      amountMinor: Number(r.amount_minor),
      currency: r.currency,
      note: r.note,
      status: r.status,
      requester: { id: r.requester_id, fullName: r.requester_name, handle: r.requester_handle, avatarColor: r.requester_color },
      payer: { id: r.payer_id, fullName: r.payer_name, handle: r.payer_handle, avatarColor: r.payer_color },
      createdAt: r.created_at,
      respondedAt: r.responded_at,
    }));
  }

  async function respondPaymentRequest(userId, requestId, action) {
    const { rows } = await store.query(
      `SELECT pr.*, ru.finpay_handle AS requester_handle
       FROM payment_requests pr
       JOIN users ru ON ru.id = pr.requester_id
       WHERE pr.id = $1`,
      [requestId]
    );
    const request = rows[0];
    if (!request) throw notFound('Payment request not found.');
    if (request.status !== 'pending') {
      throw badRequest('This payment request has already been resolved.', 'REQUEST_ALREADY_RESOLVED');
    }

    if (action === 'cancel') {
      if (request.requester_id !== userId) {
        throw forbidden('Only the requester can cancel this request.');
      }
      const { rows: updated } = await store.query(
        `UPDATE payment_requests SET status = 'cancelled', responded_at = NOW() WHERE id = $1 RETURNING *`,
        [requestId]
      );
      return { request: updated[0] };
    }

    if (request.payer_id !== userId) {
      throw forbidden('Only the payer can accept or decline this request.');
    }

    if (action === 'decline') {
      const { rows: updated } = await store.query(
        `UPDATE payment_requests SET status = 'declined', responded_at = NOW() WHERE id = $1 RETURNING *`,
        [requestId]
      );
      return { request: updated[0] };
    }

    const settled = await executeTransfer(
      userId,
      {
        recipientHandle: request.requester_handle,
        amountMinor: Number(request.amount_minor),
        category: 'transfer',
        note: request.note || 'Payment request settled',
        idempotencyKey: `req-settle-${requestId}`,
      },
      'request_settlement'
    );

    const { rows: updated } = await store.query(
      `UPDATE payment_requests
       SET status = 'accepted', transaction_id = $1, responded_at = NOW()
       WHERE id = $2 RETURNING *`,
      [settled.transaction.id, requestId]
    );
    return { request: updated[0], ...settled };
  }

  return {
    searchRecipients,
    getQuote,
    executeTransfer,
    createPaymentRequest,
    listPaymentRequests,
    respondPaymentRequest,
  };
}

module.exports = {
  ...createTransferService(),
  createTransferService,
};
