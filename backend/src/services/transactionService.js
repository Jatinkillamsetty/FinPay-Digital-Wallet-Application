'use strict';

const db = require('../db/pool');
const { notFound } = require('../utils/errors');

async function getUserWalletId(userId) {
  const { rows } = await db.query('SELECT id FROM wallets WHERE user_id = $1', [userId]);
  if (!rows[0]) throw notFound('Wallet not found.');
  return rows[0].id;
}

function mapTx(row, walletId) {
  const isCredit = row.receiver_wallet_id === walletId;
  return {
    id: row.id,
    referenceCode: row.reference_code,
    type: row.type,
    direction: isCredit ? 'credit' : 'debit',
    status: row.status,
    amountMinor: Number(row.amount_minor),
    feeMinor: Number(row.fee_minor),
    currency: row.currency,
    category: row.category,
    note: row.note,
    counterpartyName: row.counterparty_name,
    metadata: row.metadata || {},
    createdAt: row.created_at,
  };
}

async function listTransactions(userId, filters = {}) {
  const walletId = await getUserWalletId(userId);
  const page = Math.max(1, Number.parseInt(filters.page || '1', 10));
  const limit = Math.min(50, Math.max(1, Number.parseInt(filters.limit || '20', 10)));
  const offset = (page - 1) * limit;

  const conditions = ['(sender_wallet_id = $1 OR receiver_wallet_id = $1)'];
  const params = [walletId];

  if (filters.direction === 'credit') {
    conditions.push('receiver_wallet_id = $1');
  } else if (filters.direction === 'debit') {
    conditions.push('sender_wallet_id = $1');
  }

  if (filters.category && filters.category !== 'all') {
    params.push(filters.category);
    conditions.push(`category = $${params.length}`);
  }

  if (filters.status && filters.status !== 'all') {
    params.push(filters.status);
    conditions.push(`status = $${params.length}`);
  }

  if (filters.search && filters.search.trim().length > 0) {
    params.push(`%${filters.search.trim()}%`);
    conditions.push(
      `(LOWER(counterparty_name) LIKE LOWER($${params.length}) OR LOWER(note) LIKE LOWER($${params.length}) OR LOWER(reference_code) LIKE LOWER($${params.length}))`
    );
  }

  const where = conditions.join(' AND ');
  const countRes = await db.query(
    `SELECT COUNT(*)::int AS total FROM transactions WHERE ${where}`,
    params
  );

  params.push(limit, offset);
  const { rows } = await db.query(
    `SELECT id, reference_code, type, status, sender_wallet_id, receiver_wallet_id, amount_minor, fee_minor, currency, category, note, counterparty_name, metadata, created_at
     FROM transactions
     WHERE ${where}
     ORDER BY created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );

  const total = countRes.rows[0].total;
  return {
    items: rows.map((row) => mapTx(row, walletId)),
    pagination: {
      page,
      limit,
      total,
      totalPages: Math.max(1, Math.ceil(total / limit)),
    },
  };
}

async function getTransactionReceipt(userId, txId) {
  const walletId = await getUserWalletId(userId);
  const { rows } = await db.query(
    `SELECT * FROM transactions
     WHERE id = $1 AND (sender_wallet_id = $2 OR receiver_wallet_id = $2)`,
    [txId, walletId]
  );
  if (!rows[0]) throw notFound('Transaction not found.');

  const ledgerRes = await db.query(
    `SELECT direction, amount_minor, balance_after, account_code, created_at
     FROM ledger_entries WHERE transaction_id = $1 AND wallet_id = $2`,
    [txId, walletId]
  );

  return {
    ...mapTx(rows[0], walletId),
    ledgerEntry: ledgerRes.rows[0]
      ? {
          direction: ledgerRes.rows[0].direction,
          amountMinor: Number(ledgerRes.rows[0].amount_minor),
          balanceAfterMinor: ledgerRes.rows[0].balance_after !== null ? Number(ledgerRes.rows[0].balance_after) : null,
          accountCode: ledgerRes.rows[0].account_code,
        }
      : null,
    receiptIssuedAt: new Date().toISOString(),
  };
}

async function getAnalyticsSummary(userId, days = 30) {
  const walletId = await getUserWalletId(userId);
  const safeDays = Math.min(365, Math.max(7, Number.parseInt(days, 10) || 30));

  const totalsRes = await db.query(
    `SELECT
       COALESCE(SUM(CASE WHEN receiver_wallet_id = $1 THEN amount_minor ELSE 0 END), 0)::bigint AS total_inflow,
       COALESCE(SUM(CASE WHEN sender_wallet_id = $1 THEN amount_minor ELSE 0 END), 0)::bigint AS total_outflow,
       COUNT(*)::int AS tx_count
     FROM transactions
     WHERE (sender_wallet_id = $1 OR receiver_wallet_id = $1)
       AND status = 'completed'
       AND created_at >= NOW() - ($2::text || ' days')::interval`,
    [walletId, safeDays]
  );

  const categoryRes = await db.query(
    `SELECT category, SUM(amount_minor)::bigint AS total_minor, COUNT(*)::int AS count
     FROM transactions
     WHERE sender_wallet_id = $1
       AND status = 'completed'
       AND created_at >= NOW() - ($2::text || ' days')::interval
     GROUP BY category
     ORDER BY total_minor DESC`,
    [walletId, safeDays]
  );

  const dailyRes = await db.query(
    `SELECT
       DATE_TRUNC('day', created_at)::date AS day,
       COALESCE(SUM(CASE WHEN receiver_wallet_id = $1 THEN amount_minor ELSE 0 END), 0)::bigint AS inflow,
       COALESCE(SUM(CASE WHEN sender_wallet_id = $1 THEN amount_minor ELSE 0 END), 0)::bigint AS outflow
     FROM transactions
     WHERE (sender_wallet_id = $1 OR receiver_wallet_id = $1)
       AND status = 'completed'
       AND created_at >= NOW() - ($2::text || ' days')::interval
     GROUP BY day
     ORDER BY day ASC`,
    [walletId, safeDays]
  );

  const inflow = Number(totalsRes.rows[0].total_inflow);
  const outflow = Number(totalsRes.rows[0].total_outflow);

  return {
    periodDays: safeDays,
    totalInflowMinor: inflow,
    totalOutflowMinor: outflow,
    netFlowMinor: inflow - outflow,
    transactionCount: totalsRes.rows[0].tx_count,
    savingsRatePct: inflow > 0 ? Math.max(0, Math.round(((inflow - outflow) / inflow) * 100)) : 0,
    byCategory: categoryRes.rows.map((r) => ({
      category: r.category,
      totalMinor: Number(r.total_minor),
      count: r.count,
      sharePct: outflow > 0 ? Math.round((Number(r.total_minor) / outflow) * 100) : 0,
    })),
    dailySeries: dailyRes.rows.map((r) => ({
      day: r.day,
      inflowMinor: Number(r.inflow),
      outflowMinor: Number(r.outflow),
    })),
  };
}

module.exports = {
  listTransactions,
  getTransactionReceipt,
  getAnalyticsSummary,
};
