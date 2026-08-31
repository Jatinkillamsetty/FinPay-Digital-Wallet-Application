-- FinPay Initial Schema (PostgreSQL 16+)
-- Monetary amounts are strictly stored as BIGINT minor units (paise/cents)
-- to eliminate IEEE-754 floating-point rounding defects.

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

CREATE TABLE IF NOT EXISTS users (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  full_name       TEXT NOT NULL,
  email           TEXT NOT NULL UNIQUE,
  phone           TEXT UNIQUE,
  finpay_handle   TEXT NOT NULL UNIQUE,
  password_hash   TEXT NOT NULL,
  pin_hash        TEXT,
  avatar_color    TEXT NOT NULL DEFAULT '#00C896',
  kyc_tier        TEXT NOT NULL DEFAULT 'verified' CHECK (kyc_tier IN ('basic', 'verified', 'premium')),
  is_active       BOOLEAN NOT NULL DEFAULT TRUE,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_users_email_lower ON users (LOWER(email));
CREATE INDEX IF NOT EXISTS idx_users_handle_lower ON users (LOWER(finpay_handle));

CREATE TABLE IF NOT EXISTS wallets (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id           UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  currency          CHAR(3) NOT NULL DEFAULT 'INR' CHECK (currency IN ('INR', 'USD', 'EUR', 'GBP')),
  balance_minor     BIGINT NOT NULL DEFAULT 0 CHECK (balance_minor >= 0),
  daily_limit_minor BIGINT NOT NULL DEFAULT 10000000 CHECK (daily_limit_minor > 0),
  single_limit_minor BIGINT NOT NULL DEFAULT 2500000 CHECK (single_limit_minor > 0),
  is_frozen         BOOLEAN NOT NULL DEFAULT FALSE,
  version           INTEGER NOT NULL DEFAULT 1,
  created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS refresh_tokens (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash  TEXT NOT NULL UNIQUE,
  expires_at  TIMESTAMPTZ NOT NULL,
  revoked_at  TIMESTAMPTZ,
  user_agent  TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_refresh_tokens_user_id ON refresh_tokens (user_id);

CREATE TABLE IF NOT EXISTS user_preferences (
  user_id                UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  theme_mode             TEXT NOT NULL DEFAULT 'system' CHECK (theme_mode IN ('light', 'dark', 'system')),
  high_contrast          BOOLEAN NOT NULL DEFAULT FALSE,
  reduced_motion         BOOLEAN NOT NULL DEFAULT FALSE,
  text_scale             NUMERIC(3, 2) NOT NULL DEFAULT 1.00 CHECK (text_scale >= 0.85 AND text_scale <= 2.00),
  large_touch_targets    BOOLEAN NOT NULL DEFAULT FALSE,
  simplified_mode        BOOLEAN NOT NULL DEFAULT FALSE,
  verbose_screen_reader  BOOLEAN NOT NULL DEFAULT FALSE,
  biometric_lock         BOOLEAN NOT NULL DEFAULT TRUE,
  hide_balance_on_launch BOOLEAN NOT NULL DEFAULT FALSE,
  persona_preset         TEXT NOT NULL DEFAULT 'standard'
                         CHECK (persona_preset IN ('standard', 'low_vision', 'screen_reader', 'motor_friendly', 'simple_mode')),
  updated_at             TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
