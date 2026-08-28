# FinPay Architecture Guide

## Layer Responsibilities

### Mobile (`mobile/lib/`)
| Layer | Directory | Responsibility |
| --- | --- | --- |
| Core | `core/` | Design tokens (`FinPayColors`, `FinPayTypography`, `FinPayTheme`), `Result<T>`, currency formatting, validators |
| Domain | `domain/` | Immutable entities, repository contracts, business use cases (`ExecuteTransferUseCase`, `ApplyPersonaPresetUseCase`) |
| Data | `data/` | Stateless HTTP `ApiClient`, `RealtimeService` (WebSocket), `TokenStorage`, `DemoDataSource`, concrete repositories |
| Presentation | `ui/` | MVVM `ChangeNotifier` ViewModels, lean feature views, custom painters, WCAG-semantic shared widgets |

### Backend (`backend/src/`)
| Layer | Directory | Responsibility |
| --- | --- | --- |
| Config | `config/` | Validated environment variables & production secret enforcement |
| Database | `db/` | Pooled `pg` client, transactional helper `withTransaction`, SQL migrations, idempotent seed script |
| Middleware | `middleware/` | JWT verification, Zod validation, rate limiters, operational error handler |
| Services | `services/` | Business logic for auth, wallets, ACID transfers, cards, social features, and `realtimeHub` |
| Routes | `routes/` | Thin HTTP controllers delegating straight to services |

## Financial Integrity Guarantees

1. **Integer Minor Units** — All balances and amounts are stored as PostgreSQL `BIGINT` (paise/cents), preventing IEEE-754 floating-point drift.
2. **Deadlock-Safe Locking** — Fund transfers lock both wallet rows inside a single transaction sorted strictly by ascending UUID (`ORDER BY id ASC FOR UPDATE`).
3. **Idempotency Protection** — `idempotency_key` has a `UNIQUE` index on `transactions`, ensuring retried network calls return the original result without double-debiting.
4. **Immutable Double-Entry Ledger** — Every transaction writes balanced `debit` and `credit` postings into `ledger_entries` with post-transaction `balance_after` snapshots.
5. **Real-Time Post-Commit Push** — WebSocket/SSE balance events are emitted strictly **after** `COMMIT` succeeds.
