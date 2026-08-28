# FinPay — Digital Wallet Application

<p align="center">
  <strong>Cross-Platform Mobile Digital Wallet · Node.js REST API · PostgreSQL Double-Entry Ledger · WCAG 2.1 AA/AAA</strong>
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" />
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.4+-0175C2?logo=dart&logoColor=white" />
  <img alt="Node.js" src="https://img.shields.io/badge/Node.js-22-339933?logo=nodedotjs&logoColor=white" />
  <img alt="PostgreSQL" src="https://img.shields.io/badge/PostgreSQL-16-4169E1?logo=postgresql&logoColor=white" />
  <img alt="WCAG" src="https://img.shields.io/badge/WCAG-2.1%20AA%20%2F%20AAA-00B88A" />
</p>

---

## Overview

**FinPay** is a full-stack digital wallet built with **Clean Architecture**, **OOP**, and **inclusive design** at its core.

- **Flutter / Dart Cross-Platform App (`mobile/`)** — Responsive Material 3 UI for Android, iOS, and tablet/desktop (`NavigationBar` ↔ `NavigationRail`), MVVM ViewModels, immutable domain models, custom-painted charts/QR/EMV metal cards, and a first-class **Accessibility Center** tailored to 5 user personas.
- **Node.js + Express + PostgreSQL Backend (`backend/`)** — JWT authentication with refresh-token rotation, integer minor-unit (`BIGINT`) accounting, immutable double-entry ledger postings, idempotent atomic P2P transfers with deadlock-safe row locking, and **real-time balance pushes** via WebSocket (`/ws`) and Server-Sent Events (`/api/v1/stream`).
- **Interactive UI Preview (`docs/ui-preview/index.html`)** — Zero-build browser-ready preview mirroring FinPay's design system, interactive Send Money flow, virtual card controls, and live WCAG AAA / text-scale / reduced-motion modes.

---

## Architecture

```mermaid
flowchart LR
  subgraph Mobile["Flutter / Dart App (Clean Architecture + MVVM)"]
    UI["Views & Custom Painters"] --> VM["ViewModels (ChangeNotifier)"]
    VM --> UC["Domain Use Cases"]
    UC --> Repo["Repositories"]
    Repo --> API["ApiClient + WebSocket"]
  end

  subgraph Backend["Node.js + Express API"]
    Routes["REST Routes + Zod"] --> Svc["Domain Services"]
    Svc --> Hub["Realtime Hub (WS + SSE)"]
    Svc --> PG[("PostgreSQL 16\nDouble-Entry Ledger")]
  end

  API -->|HTTPS + JWT| Routes
  Hub -->|Live Balance Events| API
```

---

## Key Features

### Cross-Platform Digital Wallet (`mobile/`)
- **Executive Hero Balance Card** — Tabular numerals, privacy hide/show toggle, live sync indicator, and multi-currency switcher (`INR`, `USD`, `EUR`).
- **3-Step Accessible Send Money Flow** — Recipient selection → custom numeric keypad with quick amount chips → mandatory Review & Confirm → celebratory Receipt sheet.
- **Money Requests & Bill Splits** — Send payment requests and settle/decline incoming requests inline.
- **Virtual Metal Cards** — Custom-painted Obsidian, Emerald, Indigo, and Titanium cards with EMV chip, contactless NFC waves, reveal/mask toggle, instant freeze, channel switches, and monthly spend-limit slider.
- **Financial Insights** — Smooth Bézier cash-flow trend chart and category breakdown donut ring built with native `CustomPainter`.
- **Scan & Pay (QR)** — High-contrast vector QR matrix with accessible manual `@handle` fallback.
- **Accessibility Center** — Instant persona presets: *Standard*, *Low Vision (WCAG AAA 7:1+)*, *Screen Reader*, *Motor Friendly (56dp targets)*, and *Simple Mode*.

### Secure Backend API (`backend/`)
- **JWT Auth + Rotation** — Short-lived access tokens + SHA-256-hashed rotating refresh tokens stored in PostgreSQL.
- **ACID Double-Entry Transfers** — Deterministic `ORDER BY id ASC FOR UPDATE` locking prevents deadlocks; idempotency keys eliminate duplicate charges; every movement posts balanced debit/credit rows to `ledger_entries`.
- **Real-Time Balance Sync** — Both WebSocket (`/ws?token=...`) and SSE (`/api/v1/stream`) broadcast `balance_updated` events immediately after commit.
- **Defense in Depth** — `helmet`, CORS allowlist, `express-rate-limit`, Zod request validation, parameterized SQL, structured JSON logging, and graceful shutdown.

---

## Quick Start

### 1. Run PostgreSQL + Backend with Docker Compose
```bash
docker compose up --build
```
Or run the backend locally:
```bash
cd backend
cp .env.example .env
npm install
npm run db:migrate
npm run db:seed
npm run dev
```

Demo credentials after seeding:
- **Email:** `jatin@finpay.app`
- **Password:** `FinPay@2026`

### 2. Run Automated Backend Tests
```bash
cd backend
npm test
```

### 3. Run the Flutter App
```bash
cd mobile
flutter pub get
flutter run --dart-define=FINPAY_API_URL=http://10.0.2.2:4000/api/v1
```
> **Note:** If the backend server is not running, the Flutter app automatically offers an **Interactive Demo Mode** preloaded with realistic seeded wallet data.

### 4. Open the Interactive Browser Preview
Open [docs/ui-preview/index.html](docs/ui-preview/index.html) directly in any browser to test FinPay's screens, themes, and WCAG persona modes immediately.

---

## Documentation

- [Architecture & Ledger Design](docs/ARCHITECTURE.md)
- [REST API & WebSocket Reference](docs/API.md)
- [WCAG 2.1 AA/AAA Accessibility & Persona Guide](docs/ACCESSIBILITY.md)

---

## License

MIT © 2026 Jatin Killamsetty
