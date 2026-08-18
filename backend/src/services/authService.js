'use strict';

const bcrypt = require('bcryptjs');
const db = require('../db/pool');
const env = require('../config/env');
const {
  signAccessToken,
  signRefreshToken,
  verifyRefreshToken,
} = require('../middleware/auth');
const { conflict, unauthorized, notFound } = require('../utils/errors');
const { hashToken } = require('../utils/money');

const AVATAR_PALETTE = ['#00C896', '#5B6CFA', '#F59E0B', '#EC4899', '#06B6D4', '#8B5CF6'];

function mapUser(row) {
  return {
    id: row.id,
    fullName: row.full_name,
    email: row.email,
    phone: row.phone,
    handle: row.finpay_handle,
    avatarColor: row.avatar_color,
    kycTier: row.kyc_tier,
    createdAt: row.created_at,
  };
}

function mapWallet(row) {
  return {
    id: row.id,
    currency: row.currency,
    balanceMinor: Number(row.balance_minor),
    dailyLimitMinor: Number(row.daily_limit_minor),
    singleLimitMinor: Number(row.single_limit_minor),
    isFrozen: row.is_frozen,
    version: row.version,
    updatedAt: row.updated_at,
  };
}

function createAuthService(deps = { db }) {
  const store = deps.db;

  async function issueTokenPair(clientOrPool, user, userAgent = null) {
    const accessToken = signAccessToken(user);
    const refreshToken = signRefreshToken(user);
    const expiresAt = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);

    await clientOrPool.query(
      `INSERT INTO refresh_tokens (user_id, token_hash, expires_at, user_agent)
       VALUES ($1, $2, $3, $4)`,
      [user.id, hashToken(refreshToken), expiresAt, userAgent]
    );

    return { accessToken, refreshToken, tokenType: 'Bearer' };
  }

  async function register({ fullName, email, phone, handle, password, currency = 'INR' }, userAgent) {
    const existing = await store.query(
      'SELECT id FROM users WHERE LOWER(email) = LOWER($1) OR LOWER(finpay_handle) = LOWER($2)',
      [email, handle]
    );
    if (existing.rows.length > 0) {
      throw conflict('An account with that email or FinPay handle already exists.', 'ACCOUNT_EXISTS');
    }

    const passwordHash = await bcrypt.hash(password, env.bcryptRounds);
    const avatarColor = AVATAR_PALETTE[Math.floor(Math.random() * AVATAR_PALETTE.length)];

    return store.withTransaction(async (client) => {
      const userRes = await client.query(
        `INSERT INTO users (full_name, email, phone, finpay_handle, password_hash, avatar_color)
         VALUES ($1, $2, $3, $4, $5, $6)
         RETURNING id, full_name, email, phone, finpay_handle, avatar_color, kyc_tier, created_at`,
        [fullName, email, phone || null, handle, passwordHash, avatarColor]
      );
      const user = userRes.rows[0];

      const walletRes = await client.query(
        `INSERT INTO wallets (user_id, currency, balance_minor)
         VALUES ($1, $2, 0)
         RETURNING id, currency, balance_minor, daily_limit_minor, single_limit_minor, is_frozen, version, updated_at`,
        [user.id, currency]
      );

      await client.query('INSERT INTO user_preferences (user_id) VALUES ($1)', [user.id]);
      await client.query(
        `INSERT INTO notifications (user_id, title, body, kind)
         VALUES ($1, 'Welcome to FinPay', 'Your digital wallet is ready. Add funds or explore Accessibility presets.', 'info')`,
        [user.id]
      );

      const tokens = await issueTokenPair(client, user, userAgent);
      return {
        user: mapUser(user),
        wallet: mapWallet(walletRes.rows[0]),
        tokens,
      };
    });
  }

  async function login({ email, password }, userAgent) {
    const userRes = await store.query(
      `SELECT id, full_name, email, phone, finpay_handle, password_hash, avatar_color, kyc_tier, is_active, created_at
       FROM users WHERE LOWER(email) = LOWER($1)`,
      [email]
    );
    const user = userRes.rows[0];
    if (!user || !user.is_active) {
      throw unauthorized('Invalid email or password.', 'INVALID_CREDENTIALS');
    }

    const match = await bcrypt.compare(password, user.password_hash);
    if (!match) {
      throw unauthorized('Invalid email or password.', 'INVALID_CREDENTIALS');
    }

    const walletRes = await store.query(
      `SELECT id, currency, balance_minor, daily_limit_minor, single_limit_minor, is_frozen, version, updated_at
       FROM wallets WHERE user_id = $1`,
      [user.id]
    );

    const tokens = await issueTokenPair(store, user, userAgent);
    return {
      user: mapUser(user),
      wallet: walletRes.rows[0] ? mapWallet(walletRes.rows[0]) : null,
      tokens,
    };
  }

  async function refresh(refreshToken, userAgent) {
    let payload;
    try {
      payload = verifyRefreshToken(refreshToken);
    } catch {
      throw unauthorized('Invalid or expired refresh token.', 'INVALID_REFRESH_TOKEN');
    }

    const tokenHash = hashToken(refreshToken);
    return store.withTransaction(async (client) => {
      const tokenRes = await client.query(
        `SELECT id, user_id, revoked_at, expires_at
         FROM refresh_tokens
         WHERE token_hash = $1 FOR UPDATE`,
        [tokenHash]
      );
      const record = tokenRes.rows[0];
      if (!record || record.revoked_at || new Date(record.expires_at) < new Date()) {
        throw unauthorized('Refresh token has been revoked or expired.', 'INVALID_REFRESH_TOKEN');
      }

      // Rotate refresh token
      await client.query(
        'UPDATE refresh_tokens SET revoked_at = NOW() WHERE id = $1',
        [record.id]
      );

      const userRes = await client.query(
        `SELECT id, full_name, email, phone, finpay_handle, avatar_color, kyc_tier, created_at
         FROM users WHERE id = $1 AND is_active = TRUE`,
        [payload.sub]
      );
      if (!userRes.rows[0]) {
        throw unauthorized('Account is no longer active.', 'ACCOUNT_INACTIVE');
      }

      const tokens = await issueTokenPair(client, userRes.rows[0], userAgent);
      return { tokens, user: mapUser(userRes.rows[0]) };
    });
  }

  async function logout(refreshToken) {
    if (!refreshToken) return;
    await store.query(
      'UPDATE refresh_tokens SET revoked_at = NOW() WHERE token_hash = $1 AND revoked_at IS NULL',
      [hashToken(refreshToken)]
    );
  }

  async function getProfile(userId) {
    const userRes = await store.query(
      `SELECT id, full_name, email, phone, finpay_handle, avatar_color, kyc_tier, created_at
       FROM users WHERE id = $1`,
      [userId]
    );
    if (!userRes.rows[0]) {
      throw notFound('User not found.');
    }
    return mapUser(userRes.rows[0]);
  }

  return { register, login, refresh, logout, getProfile, mapUser, mapWallet };
}

module.exports = {
  ...createAuthService(),
  createAuthService,
  mapUser,
  mapWallet,
};
