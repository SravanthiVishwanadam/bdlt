# ⛓ MedChain — Rust + React + Blockchain

A production-quality medical records system with:
- **Rust (Actix-web)** REST API with in-memory storage
- **React + Tailwind CSS** frontend
- **Ethereum smart contract** (Solidity) for on-chain access control
- **IPFS via Pinata** for decentralised file storage

---

## 📁 Project Structure

```
medchain-rust/
├── backend/                  ← Rust / Actix-web API
│   ├── src/
│   │   ├── main.rs           # Server entry point, all routes registered
│   │   ├── models/mod.rs     # All data structures, AppState (in-memory)
│   │   ├── handlers/
│   │   │   ├── auth.rs       # register_patient, register_doctor, login
│   │   │   ├── records.rs    # upload, view, grant/revoke, audit log
│   │   │   └── users.rs      # me, wallet, search, admin endpoints
│   │   └── middleware/
│   │       └── auth.rs       # JWT encode/decode helpers
│   ├── Cargo.toml
│   └── .env.example
│
├── frontend/                 ← React + Vite + Tailwind
│   ├── src/
│   │   ├── main.jsx          # Entry point
│   │   ├── App.jsx           # Router + route guards
│   │   ├── index.css         # Tailwind + custom component classes
│   │   ├── lib/api.js        # Axios client + Auth + utilities
│   │   ├── hooks/useAuth.jsx # Auth context + provider
│   │   ├── components/
│   │   │   ├── ui/index.jsx  # Shared UI primitives
│   │   │   └── layout/Sidebar.jsx
│   │   └── pages/
│   │       ├── Login.jsx
│   │       ├── AuditLog.jsx
│   │       ├── patient/      Dashboard, UploadRecord, ViewRecords,
│   │       │                 AccessGrants, AccessRequests
│   │       ├── doctor/       Dashboard, Search, PatientRecords
│   │       └── admin/        Dashboard
│   ├── package.json
│   ├── vite.config.js
│   ├── tailwind.config.js
│   └── .env.example
│
├── smart_contract/
│   └── MedicalRecords.sol    ← Solidity 0.8.19 contract
│
└── README.md
```

---

## 🚀 Setup & Running

### 1. Backend (Rust)

```bash
# Prerequisites: Rust toolchain
# Install via: https://rustup.rs/
rustup update stable

cd medchain-rust/backend

# Copy and edit environment variables
cp .env.example .env
# (defaults work fine for local dev — no external services needed)

# Build and run (first build takes ~2 min for dependencies)
cargo run

# Or release build (faster runtime):
cargo run --release
```

API available at: **http://localhost:8000**  
Default admin login: `admin` / `admin123`

**All API routes:**
```
GET  /api/health
POST /api/auth/register/patient
POST /api/auth/register/doctor
POST /api/auth/login
GET  /api/users/me
POST /api/users/wallet
GET  /api/users/patients?q=<query>
GET  /api/users
POST /api/users/verify-doctor/<id>
POST /api/records/upload
GET  /api/records/my-records
GET  /api/records/patient/<patient_id>
POST /api/records/<id>/diagnosis
POST /api/records/grant-access
POST /api/records/revoke-access
GET  /api/records/my-grants
POST /api/records/request-access
GET  /api/records/incoming-requests
POST /api/records/respond-request/<id>
GET  /api/records/audit-log
POST /api/records/emergency-access
```

### 2. Frontend (React + Vite)

```bash
cd medchain-rust/frontend

# Install dependencies
npm install

# Copy env (default works for local Vite proxy to port 8000)
cp .env.example .env

# Start dev server
npm run dev
```

App available at: **http://localhost:3000**

> The Vite dev server proxies `/api` requests to `http://localhost:8000` automatically.

### 3. Smart Contract (Remix IDE)

1. Open **https://remix.ethereum.org**
2. Create `MedicalRecords.sol` → paste content from `smart_contract/MedicalRecords.sol`
3. **Compile** with Solidity `0.8.19`
4. **Deploy** → Environment: *Injected Provider (MetaMask)* → Sepolia Testnet
5. Copy deployed contract address → add to `backend/.env` as `CONTRACT_ADDRESS`

---

## 🔐 Authentication Flow

```
POST /api/auth/login
  → validates username + bcrypt password
  → returns { access_token, refresh_token, user }

All protected endpoints:
  Authorization: Bearer <access_token>
  → Rust handler decodes JWT, extracts user_id + role
  → Enforces role-based access
```

**JWT payload:**
```json
{ "sub": "<user-uuid>", "role": "patient|doctor|admin", "iat": 0, "exp": 0 }
```

---

## 🏗 Architecture

```
React (Vite)              Rust (Actix-web)           Ethereum
─────────────             ──────────────────          ─────────
Login page      →  POST /auth/login
                ←  JWT tokens

Upload page     →  POST /records/upload  →  Pinata IPFS  →  CID
                                         →  addRecord(CID) tx
                ←  { ipfs_hash, tx_hash, record }

Grant access    →  POST /records/grant-access  →  grantAccess(doctor)
                ←  { message, tx_hash }

Doctor views    →  GET /records/patient/<id>
                   [checks in-memory AccessGrant table]
                ←  [ records ]
```

**In-memory storage** uses `DashMap<Uuid, T>` — a concurrent HashMap. All state lives in `AppState` wrapped in `Arc`. On server restart, data resets. For production, swap for PostgreSQL via `sqlx`.

---

## 🎨 Design System

The frontend uses a custom Tailwind design language:

| Token | Value |
|-------|-------|
| Background | `#0a0f1e` (deep navy) |
| Surface | `#0f1829` |
| Accent | `#00d4aa` (electric teal) |
| Font Display | Syne (headings) |
| Font Body | DM Sans |
| Font Mono | DM Mono (hashes, code) |

Custom component classes defined in `src/index.css`:
- `.glass-card` — navy card with teal border
- `.input-field` — styled form inputs
- `.btn-primary` / `.btn-secondary` / `.btn-danger`
- `.badge-*` — status pills
- `.hash-chip` — clickable hash with copy behavior
- `.upload-zone` — drag-and-drop area

---

## 🔧 Production Checklist

```bash
# Backend
JWT_SECRET=<64-char random string>
# Replace DashMap storage with sqlx + PostgreSQL
# Add rate limiting middleware
# Enable TLS

# Frontend
npm run build
# Serve dist/ with Nginx
# Set VITE_API_URL=https://api.yourdomain.com

# Smart contract
# Deploy to mainnet or Polygon/Arbitrum for lower fees
# Use MetaMask signing on frontend (ethers.js) instead of admin relay
```

---

## 💡 Key Design Decisions

1. **In-memory storage** — `DashMap` is thread-safe with lock-free concurrent reads, making it ideal for prototyping. Structurally identical to adding sqlx — just swap the store.

2. **Admin relay for blockchain** — transactions are signed by the admin wallet server-side. Production should use MetaMask signing (EIP-712 typed data) client-side.

3. **Fake IPFS CIDs in prototype** — if `PINATA_API_KEY` is blank, deterministic UUID-based CIDs are generated. Swap `upload_record` handler to call Pinata's multipart endpoint.

4. **Unified AppState** — all five maps share a single `Arc<AppState>` injected via Actix's `web::Data`. Thread-safe with zero locking overhead for reads.
