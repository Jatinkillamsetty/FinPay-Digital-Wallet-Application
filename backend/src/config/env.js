'use strict';

require('dotenv').config();

const parseIntEnv = (value, fallback) => {
  const parsed = Number.parseInt(value, 10);
  return Number.isFinite(parsed) && parsed >= 0 ? parsed : fallback;
};

const env = {
  nodeEnv: process.env.NODE_ENV || 'development',
  isProd: process.env.NODE_ENV === 'production',
  isTest: process.env.NODE_ENV === 'test',
  port: parseIntEnv(process.env.PORT, 4000),
  corsOrigin: process.env.CORS_ORIGIN || '*',
  databaseUrl:
    process.env.DATABASE_URL ||
    'postgres://finpay_app:finpay_dev_secret@localhost:5432/finpay',
  dbPoolMax: parseIntEnv(process.env.DB_POOL_MAX, 20),
  dbSsl: process.env.DB_SSL === 'true',
  jwtAccessSecret:
    process.env.JWT_ACCESS_SECRET ||
    'finpay-dev-access-secret-please-override-in-production-32b',
  jwtRefreshSecret:
    process.env.JWT_REFRESH_SECRET ||
    'finpay-dev-refresh-secret-please-override-in-production-32b',
  jwtAccessTtl: process.env.JWT_ACCESS_TTL || '15m',
  jwtRefreshTtl: process.env.JWT_REFRESH_TTL || '7d',
  bcryptRounds: parseIntEnv(process.env.BCRYPT_ROUNDS, 10),
  rateLimitWindowMs: parseIntEnv(process.env.RATE_LIMIT_WINDOW_MS, 15 * 60 * 1000),
  rateLimitMax: parseIntEnv(process.env.RATE_LIMIT_MAX, 300),
  transferFeeBps: parseIntEnv(process.env.TRANSFER_FEE_BPS, 0),
};

if (env.isProd) {
  if (!process.env.JWT_ACCESS_SECRET || process.env.JWT_ACCESS_SECRET.length < 32) {
    throw new Error('JWT_ACCESS_SECRET must be set to at least 32 characters in production.');
  }
  if (!process.env.JWT_REFRESH_SECRET || process.env.JWT_REFRESH_SECRET.length < 32) {
    throw new Error('JWT_REFRESH_SECRET must be set to at least 32 characters in production.');
  }
}

module.exports = env;
