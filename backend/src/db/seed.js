'use strict';

const bcrypt = require('bcryptjs');
const crypto = require('crypto');
const { pool, withTransaction } = require('./pool');

const DEMO_USERS = [
  {
    fullName: 'Jatin Killamsetty',
    email: 'jatin@finpay.app',
    phone: '+919876543210',
    handle: 'jatin',
    avatarColor: '#00C896',
    balanceMinor: 14852050, // ₹1,48,520.50
    kycTier: 'premium',
  },
  {
    fullName: 'Ananya Sharma',
    email: 'ananya@finpay.app',
    phone: '+919876543211',
    handle: 'ananya',
    avatarColor: '#5B6CFA',
    balanceMinor: 6420000,
    kycTier: 'verified',
  },
  {
    fullName: 'Rohan Verma',
    email: 'rohan@finpay.app',
    phone: '+919876543212',
    handle: 'rohan',
    avatarColor: '#F59E0B',
    balanceMinor: 3915075,
    kycTier: 'verified',
  },
  {
    fullName: 'Maya Nair',
    email: 'maya@finpay.app',
    phone: '+919876543213',
    handle: 'maya',
    avatarColor: '#EC4899',
    balanceMinor: 9240025,
    kycTier: 'verified',
  },
];

async function seed() {
  const passwordHash = await bcrypt.hash('FinPay@2026', 10);
  const pinHash = await bcrypt.hash('2580', 10);

  await withTransaction(async (client) => {
    const usersByHandle = {};

    for (const user of DEMO_USERS) {
      const { rows } = await client.query(
        `INSERT INTO users (full_name, email, phone, finpay_handle, password_hash, pin_hash, avatar_color, kyc_tier)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
         ON CONFLICT (email) DO UPDATE SET full_name = EXCLUDED.full_name
         RETURNING id, full_name, finpay_handle`,
        [
          user.fullName,
          user.email,
          user.phone,
          user.handle,
          passwordHash,
          pinHash,
          user.avatarColor,
          user.kycTier,
        ]
      );
      const userId = rows[0].id;
      usersByHandle[user.handle] = { id: userId, ...user };

      const walletRes = await client.query(
        `INSERT INTO wallets (user_id, currency, balance_minor)
         VALUES ($1, 'INR', $2)
         ON CONFLICT (user_id) DO NOTHING
         RETURNING id`,
        [userId, user.balanceMinor]
      );
      if (walletRes.rows[0]) {
        usersByHandle[user.handle].walletId = walletRes.rows[0].id;
      } else {
        const existingWallet = await client.query(
          'SELECT id FROM wallets WHERE user_id = $1',
          [userId]
        );
        usersByHandle[user.handle].walletId = existingWallet.rows[0].id;
      }

      await client.query(
        `INSERT INTO user_preferences (user_id) VALUES ($1) ON CONFLICT (user_id) DO NOTHING`,
        [userId]
      );
    }

    const jatin = usersByHandle.jatin;
    const ananya = usersByHandle.ananya;
    const rohan = usersByHandle.rohan;
    const maya = usersByHandle.maya;

    // Saved contacts
    for (const [contact, fav] of [
      [ananya, true],
      [rohan, true],
      [maya, false],
    ]) {
      await client.query(
        `INSERT INTO contacts (owner_id, contact_id, is_favorite)
         VALUES ($1, $2, $3)
         ON CONFLICT (owner_id, contact_id) DO NOTHING`,
        [jatin.id, contact.id, fav]
      );
    }

    // Seed virtual cards if none exist
    const { rows: cardCount } = await client.query(
      'SELECT COUNT(*)::int AS count FROM virtual_cards WHERE user_id = $1',
      [jatin.id]
    );
    if (cardCount[0].count === 0) {
      await client.query(
        `INSERT INTO virtual_cards
         (user_id, label, brand, theme, last4, masked_number, expiry_month, expiry_year, monthly_limit_minor, spent_this_month_minor, international_enabled)
         VALUES
         ($1, 'FinPay Obsidian', 'VISA', 'obsidian', '4829', '•••• •••• •••• 4829', 9, 2030, 15000000, 3420050, TRUE),
         ($1, 'Everyday Emerald', 'MASTERCARD', 'emerald', '7314', '•••• •••• •••• 7314', 4, 2029, 5000000, 1285000, FALSE),
         ($1, 'Travel Indigo', 'VISA', 'indigo', '9052', '•••• •••• •••• 9052', 11, 2031, 10000000, 0, TRUE)`,
        [jatin.id]
      );
    }

    // Seed realistic transactions if none exist
    const { rows: txCount } = await client.query('SELECT COUNT(*)::int AS count FROM transactions');
    if (txCount[0].count === 0) {
      const sampleTx = [
        { type: 'topup', from: null, to: jatin.walletId, amount: 12500000, category: 'salary', note: 'Monthly stipend deposit', party: 'HDFC Bank •••• 3018', daysAgo: 20 },
        { type: 'transfer', from: jatin.walletId, to: ananya.walletId, amount: 245000, category: 'food', note: 'Team lunch split', party: 'Ananya Sharma', daysAgo: 12 },
        { type: 'card_payment', from: jatin.walletId, to: null, amount: 189900, category: 'entertainment', note: 'Streaming annual bundle', party: 'StreamFlix', daysAgo: 10 },
        { type: 'transfer', from: rohan.walletId, to: jatin.walletId, amount: 350000, category: 'travel', note: 'Cab & airport share', party: 'Rohan Verma', daysAgo: 8 },
        { type: 'card_payment', from: jatin.walletId, to: null, amount: 429900, category: 'shopping', note: 'Wireless headphones', party: 'AudioTech Store', daysAgo: 6 },
        { type: 'card_payment', from: jatin.walletId, to: null, amount: 164500, category: 'bills', note: 'Electricity & fiber bill', party: 'Metro Grid', daysAgo: 4 },
        { type: 'transfer', from: jatin.walletId, to: maya.walletId, amount: 150000, category: 'health', note: 'Gym membership split', party: 'Maya Nair', daysAgo: 2 },
        { type: 'transfer', from: ananya.walletId, to: jatin.walletId, amount: 95000, category: 'food', note: 'Coffee & bakery', party: 'Ananya Sharma', daysAgo: 1 },
      ];

      for (const tx of sampleTx) {
        const ref = `FP-${crypto.randomBytes(4).toString('hex').toUpperCase()}`;
        const createdAt = new Date(Date.now() - tx.daysAgo * 86_400_000);
        const res = await client.query(
          `INSERT INTO transactions
           (reference_code, type, status, sender_wallet_id, receiver_wallet_id, amount_minor, fee_minor, currency, category, note, counterparty_name, created_at)
           VALUES ($1, $2, 'completed', $3, $4, $5, 0, 'INR', $6, $7, $8, $9)
           RETURNING id`,
          [ref, tx.type, tx.from, tx.to, tx.amount, tx.category, tx.note, tx.party, createdAt]
        );
        const txId = res.rows[0].id;
        if (tx.from) {
          await client.query(
            `INSERT INTO ledger_entries (transaction_id, wallet_id, direction, amount_minor, account_code, created_at)
             VALUES ($1, $2, 'debit', $3, 'user_wallet', $4)`,
            [txId, tx.from, tx.amount, createdAt]
          );
        }
        if (tx.to) {
          await client.query(
            `INSERT INTO ledger_entries (transaction_id, wallet_id, direction, amount_minor, account_code, created_at)
             VALUES ($1, $2, 'credit', $3, 'user_wallet', $4)`,
            [txId, tx.to, tx.amount, createdAt]
          );
        }
      }

      // Incoming payment request for demo
      await client.query(
        `INSERT INTO payment_requests (requester_id, payer_id, amount_minor, currency, note, status)
         VALUES ($1, $2, 125000, 'INR', 'Weekend concert ticket share', 'pending')`,
        [rohan.id, jatin.id]
      );

      // Notifications
      await client.query(
        `INSERT INTO notifications (user_id, title, body, kind, is_read)
         VALUES
         ($1, 'Payment received', 'Ananya Sharma sent you ₹950.00 for Coffee & bakery.', 'transfer_in', FALSE),
         ($1, 'Money request', 'Rohan Verma requested ₹1,250.00 for Weekend concert ticket share.', 'request', FALSE),
         ($1, 'Security verified', 'New biometric login protection enabled on your device.', 'security', TRUE)`,
        [jatin.id]
      );
    }
  });

  console.log('[seed] FinPay demo data ready. Login: jatin@finpay.app / FinPay@2026');
}

if (require.main === module) {
  seed()
    .then(() => pool.end())
    .catch((err) => {
      console.error('[seed] Failed:', err);
      process.exit(1);
    });
}

module.exports = { seed, DEMO_USERS };
