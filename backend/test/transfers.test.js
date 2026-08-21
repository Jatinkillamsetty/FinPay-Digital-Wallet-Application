'use strict';

const { describe, it } = require('node:test');
const assert = require('node:assert/strict');
const { createTransferService } = require('../src/services/transferService');
const { createWalletService } = require('../src/services/walletService');

function createMockHub() {
  const events = [];
  return {
    events,
    emitBalanceUpdate: (userId, wallet, reason) =>
      events.push({ type: 'balance_updated', userId, balanceMinor: wallet.balanceMinor, reason }),
    emitToUser: (userId, event, data) => events.push({ type: event, userId, data }),
  };
}

function createInMemoryTransferDb({
  senderBalance = 100000,
  receiverBalance = 20000,
  senderFrozen = false,
  dailyLimit = 10000000,
  singleLimit = 2500000,
  spentToday = 0,
} = {}) {
  const state = {
    wallets: {
      'w-sender': {
        id: 'w-sender',
        user_id: 'u-sender',
        currency: 'INR',
        balance_minor: senderBalance,
        daily_limit_minor: dailyLimit,
        single_limit_minor: singleLimit,
        is_frozen: senderFrozen,
        version: 1,
        updated_at: new Date(),
      },
      'w-receiver': {
        id: 'w-receiver',
        user_id: 'u-receiver',
        currency: 'INR',
        balance_minor: receiverBalance,
        daily_limit_minor: 10000000,
        single_limit_minor: 2500000,
        is_frozen: false,
        version: 1,
        updated_at: new Date(),
      },
    },
    transactions: [],
    ledgerEntries: [],
    notifications: [],
  };

  const client = {
    async query(sql, params = []) {
      const q = sql.replace(/\s+/g, ' ').trim();
      if (q.startsWith('SELECT * FROM transactions WHERE idempotency_key')) {
        const hit = state.transactions.find((t) => t.idempotency_key === params[0]);
        return { rows: hit ? [hit] : [] };
      }
      if (q.includes('FROM users u JOIN wallets w')) {
        const ident = String(params[0]).toLowerCase();
        if (ident === 'ananya' || ident === 'ananya@finpay.app') {
          return {
            rows: [
              {
                id: 'u-receiver',
                full_name: 'Ananya Sharma',
                email: 'ananya@finpay.app',
                finpay_handle: 'ananya',
                avatar_color: '#5B6CFA',
                wallet_id: 'w-receiver',
                currency: 'INR',
                is_frozen: state.wallets['w-receiver'].is_frozen,
              },
            ],
          };
        }
        return { rows: [] };
      }
      if (q.includes('FROM wallets w JOIN users u')) {
        return {
          rows: [{ ...state.wallets['w-sender'], owner_name: 'Jatin', owner_handle: 'jatin' }],
        };
      }
      if (q.startsWith('SELECT * FROM wallets WHERE id = ANY')) {
        return { rows: [state.wallets['w-receiver'], state.wallets['w-sender']] };
      }
      if (q.startsWith('SELECT * FROM wallets WHERE user_id')) {
        const w = Object.values(state.wallets).find((item) => item.user_id === params[0]);
        return { rows: w ? [w] : [] };
      }
      if (q.includes('spent_today')) {
        return { rows: [{ spent_today: spentToday }] };
      }
      if (q.startsWith('UPDATE wallets SET balance_minor = balance_minor -')) {
        const w = state.wallets[params[1]];
        w.balance_minor -= params[0];
        w.version += 1;
        return { rows: [{ ...w }] };
      }
      if (q.startsWith('UPDATE wallets SET balance_minor = balance_minor +')) {
        const w = state.wallets[params[1]];
        w.balance_minor += params[0];
        w.version += 1;
        return { rows: [{ ...w }] };
      }
      if (q.startsWith('INSERT INTO transactions')) {
        const tx = {
          id: `tx-${state.transactions.length + 1}`,
          reference_code: params[0],
          idempotency_key: params[1],
          type: params[2],
          status: 'completed',
          sender_wallet_id: params[3],
          receiver_wallet_id: params[4],
          amount_minor: params[5],
          fee_minor: params[6],
          currency: params[7],
          category: params[8],
          note: params[9],
          counterparty_name: params[10],
          created_at: new Date(),
        };
        state.transactions.push(tx);
        return { rows: [tx] };
      }
      if (q.startsWith('INSERT INTO ledger_entries')) {
        state.ledgerEntries.push({ sql: q, params });
        return { rows: [] };
      }
      if (q.startsWith('INSERT INTO notifications')) {
        state.notifications.push({ sql: q, params });
        return { rows: [] };
      }
      throw new Error(`Unhandled mock SQL: ${q}`);
    },
  };

  return {
    state,
    query: client.query,
    withTransaction: async (cb) => cb(client),
  };
}

describe('Atomic Fund Transfer Engine', () => {
  it('executes transfer atomically, writes double-entry ledger, and emits realtime updates', async () => {
    const db = createInMemoryTransferDb({ senderBalance: 100000, receiverBalance: 25000 });
    const hub = createMockHub();
    const service = createTransferService({ db, realtimeHub: hub });

    const res = await service.executeTransfer('u-sender', {
      recipientHandle: '@ananya',
      amountMinor: 30000,
      category: 'food',
      note: 'Dinner split',
      idempotencyKey: 'idem-001',
    });

    assert.equal(res.idempotentReplay, false);
    assert.equal(db.state.wallets['w-sender'].balance_minor, 70000);
    assert.equal(db.state.wallets['w-receiver'].balance_minor, 55000);
    assert.equal(db.state.ledgerEntries.length, 1);
    assert.equal(hub.events.length, 2);
    assert.equal(hub.events[0].balanceMinor, 70000);
    assert.equal(hub.events[1].balanceMinor, 55000);

    // Replay with identical idempotency key does NOT double-charge
    const replay = await service.executeTransfer('u-sender', {
      recipientHandle: '@ananya',
      amountMinor: 30000,
      idempotencyKey: 'idem-001',
    });
    assert.equal(replay.idempotentReplay, true);
    assert.equal(db.state.wallets['w-sender'].balance_minor, 70000);
    assert.equal(hub.events.length, 2);
  });

  it('rejects insufficient balance without mutating wallets', async () => {
    const db = createInMemoryTransferDb({ senderBalance: 5000 });
    const hub = createMockHub();
    const service = createTransferService({ db, realtimeHub: hub });

    await assert.rejects(
      () => service.executeTransfer('u-sender', { recipientHandle: '@ananya', amountMinor: 20000 }),
      { code: 'INSUFFICIENT_FUNDS' }
    );
    assert.equal(db.state.wallets['w-sender'].balance_minor, 5000);
    assert.equal(hub.events.length, 0);
  });

  it('blocks transfers from frozen wallets and exceeding daily limits', async () => {
    const frozenDb = createInMemoryTransferDb({ senderFrozen: true });
    const frozenSvc = createTransferService({ db: frozenDb, realtimeHub: createMockHub() });
    await assert.rejects(
      () => frozenSvc.executeTransfer('u-sender', { recipientHandle: '@ananya', amountMinor: 1000 }),
      { code: 'SENDER_WALLET_FROZEN' }
    );

    const limitDb = createInMemoryTransferDb({ dailyLimit: 50000, spentToday: 40000 });
    const limitSvc = createTransferService({ db: limitDb, realtimeHub: createMockHub() });
    await assert.rejects(
      () => limitSvc.executeTransfer('u-sender', { recipientHandle: '@ananya', amountMinor: 15000 }),
      { code: 'DAILY_LIMIT_EXCEEDED' }
    );
  });

  it('supports wallet top-up and emits live balance event', async () => {
    const db = createInMemoryTransferDb({ senderBalance: 10000 });
    const hub = createMockHub();
    const walletSvc = createWalletService({ db, realtimeHub: hub });

    const res = await walletSvc.topup('u-sender', { amountMinor: 25000, source: 'HDFC Bank' });
    assert.equal(res.wallet.balanceMinor, 35000);
    assert.equal(hub.events.length, 1);
    assert.equal(hub.events[0].reason, 'topup');
  });
});
