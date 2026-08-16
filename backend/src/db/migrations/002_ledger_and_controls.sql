-- FinPay Double-Entry Ledger, Transfers, Cards, Contacts & Notifications

CREATE TABLE IF NOT EXISTS transactions (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reference_code    TEXT NOT NULL UNIQUE,
  idempotency_key   TEXT UNIQUE,
  type              TEXT NOT NULL CHECK (type IN ('transfer', 'topup', 'withdrawal', 'request_settlement', 'card_payment', 'refund')),
  status            TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('pending', 'completed', 'failed', 'reversed')),
  sender_wallet_id  UUID REFERENCES wallets(id) ON DELETE SET NULL,
  receiver_wallet_id UUID REFERENCES wallets(id) ON DELETE SET NULL,
  amount_minor      BIGINT NOT NULL CHECK (amount_minor > 0),
  fee_minor         BIGINT NOT NULL DEFAULT 0 CHECK (fee_minor >= 0),
  currency          CHAR(3) NOT NULL DEFAULT 'INR',
  category          TEXT NOT NULL DEFAULT 'transfer'
                    CHECK (category IN ('transfer', 'food', 'shopping', 'bills', 'travel', 'entertainment', 'health', 'salary', 'topup', 'withdrawal', 'other')),
  note              TEXT NOT NULL DEFAULT '',
  counterparty_name TEXT NOT NULL DEFAULT '',
  metadata          JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_tx_sender_created ON transactions (sender_wallet_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_tx_receiver_created ON transactions (receiver_wallet_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_tx_category ON transactions (category);
CREATE INDEX IF NOT EXISTS idx_tx_created_at ON transactions (created_at DESC);

-- Immutable double-entry ledger postings (sum of debit + credit per tx = 0)
CREATE TABLE IF NOT EXISTS ledger_entries (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  transaction_id  UUID NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
  wallet_id       UUID REFERENCES wallets(id) ON DELETE SET NULL,
  direction       TEXT NOT NULL CHECK (direction IN ('debit', 'credit')),
  amount_minor    BIGINT NOT NULL CHECK (amount_minor > 0),
  balance_after   BIGINT CHECK (balance_after >= 0),
  account_code    TEXT NOT NULL DEFAULT 'user_wallet',
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_ledger_tx ON ledger_entries (transaction_id);
CREATE INDEX IF NOT EXISTS idx_ledger_wallet ON ledger_entries (wallet_id, created_at DESC);

CREATE TABLE IF NOT EXISTS payment_requests (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  requester_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  payer_id        UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  amount_minor    BIGINT NOT NULL CHECK (amount_minor > 0),
  currency        CHAR(3) NOT NULL DEFAULT 'INR',
  note            TEXT NOT NULL DEFAULT '',
  status          TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'declined', 'cancelled')),
  transaction_id  UUID REFERENCES transactions(id) ON DELETE SET NULL,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  responded_at    TIMESTAMPTZ,
  CHECK (requester_id <> payer_id)
);

CREATE INDEX IF NOT EXISTS idx_requests_payer ON payment_requests (payer_id, status);
CREATE INDEX IF NOT EXISTS idx_requests_requester ON payment_requests (requester_id, status);

CREATE TABLE IF NOT EXISTS virtual_cards (
  id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id              UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  label                TEXT NOT NULL,
  brand                TEXT NOT NULL DEFAULT 'VISA' CHECK (brand IN ('VISA', 'MASTERCARD')),
  theme                TEXT NOT NULL DEFAULT 'obsidian' CHECK (theme IN ('obsidian', 'emerald', 'indigo', 'titanium')),
  last4                CHAR(4) NOT NULL,
  masked_number        TEXT NOT NULL,
  expiry_month         SMALLINT NOT NULL CHECK (expiry_month BETWEEN 1 AND 12),
  expiry_year          SMALLINT NOT NULL,
  is_frozen            BOOLEAN NOT NULL DEFAULT FALSE,
  online_enabled       BOOLEAN NOT NULL DEFAULT TRUE,
  contactless_enabled  BOOLEAN NOT NULL DEFAULT TRUE,
  international_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  monthly_limit_minor  BIGINT NOT NULL DEFAULT 5000000 CHECK (monthly_limit_minor > 0),
  spent_this_month_minor BIGINT NOT NULL DEFAULT 0 CHECK (spent_this_month_minor >= 0),
  created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_cards_user ON virtual_cards (user_id);

CREATE TABLE IF NOT EXISTS contacts (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  contact_id  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  nickname    TEXT,
  is_favorite BOOLEAN NOT NULL DEFAULT FALSE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (owner_id, contact_id),
  CHECK (owner_id <> contact_id)
);

CREATE TABLE IF NOT EXISTS notifications (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title       TEXT NOT NULL,
  body        TEXT NOT NULL,
  kind        TEXT NOT NULL DEFAULT 'info' CHECK (kind IN ('transfer_in', 'transfer_out', 'request', 'security', 'card', 'info')),
  is_read     BOOLEAN NOT NULL DEFAULT FALSE,
  metadata    JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_notifications_user_created ON notifications (user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS schema_migrations (
  filename    TEXT PRIMARY KEY,
  applied_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
