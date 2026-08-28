# FinPay REST & Real-Time API Reference

Base URL: `http://localhost:4000/api/v1`

## Authentication
| Method | Endpoint | Description |
| --- | --- | --- |
| `POST` | `/auth/register` | Create user, wallet, preferences & return JWT pair |
| `POST` | `/auth/login` | Authenticate with email/password & return JWT pair |
| `POST` | `/auth/refresh` | Rotate refresh token & issue new access token |
| `POST` | `/auth/logout` | Revoke refresh token |
| `GET` | `/auth/me` | Fetch profile, wallet & accessibility preferences |

## Wallet & Balance
| Method | Endpoint | Description |
| --- | --- | --- |
| `GET` | `/wallet` | Get full wallet metadata & limits |
| `GET` | `/wallet/balance` | Lightweight live balance & version |
| `POST` | `/wallet/topup` | Add funds (supports `idempotencyKey`) |
| `POST` | `/wallet/withdraw` | Withdraw funds to linked bank |
| `PATCH` | `/wallet/limits` | Update daily & single-transaction limits |
| `PATCH` | `/wallet/freeze` | Freeze or unfreeze wallet |

## Transfers & Requests
| Method | Endpoint | Description |
| --- | --- | --- |
| `GET` | `/transfers/recipients/search?q=` | Search users by name, `@handle`, or email |
| `GET` | `/transfers/quote?recipientHandle=&amountMinor=` | Instant fee & eligibility preview |
| `POST` | `/transfers` | Atomic double-entry P2P transfer (`Idempotency-Key` supported) |
| `GET` | `/transfers/requests` | List incoming & outgoing payment requests |
| `POST` | `/transfers/requests` | Create a payment request |
| `POST` | `/transfers/requests/:id/respond` | `accept`, `decline`, or `cancel` a request |

## Ledger, Cards & Social
| Method | Endpoint | Description |
| --- | --- | --- |
| `GET` | `/transactions` | Paginated ledger (`direction`, `category`, `search`, `page`, `limit`) |
| `GET` | `/transactions/:id/receipt` | Full receipt + `ledger_entries` snapshot |
| `GET` | `/transactions/analytics/summary?days=30` | Cash-flow totals, category shares & daily series |
| `GET/POST` | `/cards` | List or issue virtual debit cards |
| `PATCH` | `/cards/:id/freeze` | Freeze or unfreeze virtual card |
| `PATCH` | `/cards/:id/controls` | Toggle online/contactless/international & monthly limit |
| `GET/POST` | `/contacts` | Manage saved recipients |
| `GET/PATCH` | `/notifications` | List & mark notifications read |
| `GET/PATCH` | `/preferences` | Sync WCAG accessibility persona & theme preferences |

## Real-Time Balance Updates
- **WebSocket:** `ws://localhost:4000/ws?token=<ACCESS_TOKEN>`
- **SSE Fallback:** `GET /api/v1/stream?token=<ACCESS_TOKEN>`

Event payload:
```json
{
  "event": "balance_updated",
  "data": {
    "balanceMinor": 14352050,
    "currency": "INR",
    "version": 2,
    "reason": "transfer_out",
    "ts": "2026-12-31T08:30:00.000Z"
  }
}
```
