# CryptoPay / Cpay - Complete Project Documentation

## 1. Project Summary

CryptoPay (also named Cpay) is a full-stack decentralized application for wallet authentication, KYC verification, multi-token payments, supply-chain tracking, fiat on/off-ramp workflows, loans, and Polygon transaction-risk analysis.

The repository contains:

- A Next.js 12 frontend and API layer
- An Express/TypeScript backend
- PostgreSQL persistence through Docker or a local PostgreSQL instance
- Supabase integration
- Polygon and EVM smart contracts built with Hardhat
- Python machine-learning training and inference pipelines
- Test scripts, datasets, model artifacts, logs, and evidence exports

Repository: https://github.com/poornachan9-hub/Cpay

## 2. Working Architecture

```text
Browser / MetaMask / WalletConnect
        |
        v
Next.js Frontend (localhost:3000)
  |                         |
  | REST API routes         | Wagmi / Ethers / RainbowKit
  v                         v
Express Backend            Polygon / Sepolia / localhost RPC
(localhost:4000)           |
  |                        v
  |                 Smart Contracts
  v                 - CryptoPaymentGateway
PostgreSQL         - CropLoan
Supabase           - MockERC20
Pinata IPFS

Python ML inference (spawned by Next.js API)
  - predict_tx.py
  - Domain-specific joblib models
```

## 3. Main Components

### 3.1 Frontend

The frontend is in `pages/` and `components/`. It uses Next.js pages, Tailwind CSS, Wagmi, Ethers, and RainbowKit.

Important pages:

| Page | Purpose |
|---|---|
| `/` | Landing and application entry |
| `/dashboard` | Main authenticated dashboard |
| `/transfer` | Polygon transfer and transaction-risk prediction |
| `/payments` | Payment and merchant workflows |
| `/fiat-checkout` | Fiat checkout interface |
| `/payouts` | Merchant payout interface |
| `/kyc` | PAN/Aadhaar KYC workflow |
| `/shipments` | Shipment list |
| `/shipments/create` | Create supply-chain shipment |
| `/shipments/tracking` | Track supply-chain shipment |
| `/loans` | Loan management and predictions |
| `/dex` | DEX and swap interface |
| `/ai-analytics` | ML metrics and analytics |
| `/analytics` | Transaction analytics |
| `/admin` | Administrative controls |
| `/users` | User management |
| `/transactions` | Transaction history |
| `/products` | Product management |
| `/settings` | Application settings |

Frontend API routes include:

- `/api/predict-tx-risk`
- `/api/ml-evaluation`
- `/api/auth/nonce`
- `/api/auth/verify`
- `/api/loans`
- `/api/payments/record`
- `/api/payments/verification`
- `/api/onramp`
- `/api/offramp`
- `/api/notify-checkout`
- `/api/supabase-health`

### 3.2 Backend

The Express backend is under `backend/src/` and listens on port 4000.

Route groups:

| Base | Routes |
|---|---|
| `/health` | Database health and status |
| `/auth` | Wallet nonce and signature verification |
| `/kyc` | KYC status, Aadhaar/PAN workflows, metadata, and finalization |
| `/uploads` | Protected image and metadata uploads |
| `/api/ai` | Credit-default, OCR, and custom-loan risk endpoints |

Primary backend services:

- PostgreSQL connection pool
- JWT wallet authentication
- PAN verification integration
- Aadhaar offline verification
- Pinata/IPFS storage
- Ethers.js blockchain interactions
- Custom-loan and credit-default ML endpoints
- Notification service

### 3.3 Smart Contracts

The contracts are under `web3/contracts/`.

- `CryptoPaymentGateway.sol`: payment gateway with KYC, products, ETH/USDT/USDC payments, merchant balances, payouts, fees, platform analytics, pausing, and reentrancy protection
- `MockERC20.sol`: local/test ERC-20 token
- `CropLoan.sol`: crop-loan contract using an approved USDC/USDT-style token

Hardhat supports localhost, Polygon, Sepolia, and configured custom networks.

### 3.4 Polygon Transaction-Risk ML

The production risk pipeline is under `polygon-ml-dataset/`.

- `predict_tx.py`: domain routing and prediction
- `train_domain_models.py`: domain model training
- `run_50k_experiments.py`: benchmark experiments
- `threshold_analysis.py`: threshold calibration
- `data/`: collected datasets
- `results_50000/domain_models/`: production joblib artifacts

Pre-execution features are:

1. `gas_limit`
2. `gas_price_gwei`
3. `value_native`

Post-execution fields such as `gas_used`, `gas_fee_native`, and transaction success are not production inputs.

Domain routing:

| Destination/domain | Production model |
|---|---|
| Uniswap | DEX Random Forest |
| Seaport/marketplace | Marketplace Logistic Regression |
| USDT/USDC token domain | Token Random Forest |
| Aave | Explicit rule/state-check path, not ML |
| Unknown contract | General fallback Random Forest |

The prediction is advisory. It does not guarantee that a transaction will succeed or fail.

## 4. Complete Workflow

### 4.1 Application Startup

1. Run `setup.bat` for first-time dependency setup.
2. Start PostgreSQL through Docker or configure `DATABASE_URL`.
3. Copy `.env.example` files to active `.env` files and fill them locally.
4. Run `start.bat` or start the frontend and backend manually.
5. Open `http://localhost:3000`.
6. Use the backend health endpoint at `http://localhost:4000/health`.

### 4.2 Wallet Authentication

1. User connects a wallet.
2. Frontend requests a nonce from `/auth/nonce`.
3. Wallet signs the nonce message.
4. Frontend sends the signature to `/auth/verify`.
5. Backend validates it and issues a JWT.
6. Protected routes use the bearer token.

### 4.3 KYC Workflow

1. User submits PAN information.
2. Backend validates PAN format and calls the configured PAN service.
3. User uploads an Aadhaar offline-eKYC ZIP with a share code.
4. Backend extracts/verifies the XML information and Aadhaar proof hash.
5. Proof hashes are checked against duplicates.
6. Finalization requires both PAN and Aadhaar to pass.
7. KYC metadata is stored as IPFS proof data.
8. The on-chain KYC review/finalization path records the result when configured.

### 4.4 Payment Workflow

1. User selects a product and token.
2. Frontend reads wallet state and USDT/USDC balances.
3. For ERC-20 payments, wallet approval is requested if needed.
4. Payment is submitted to the payment gateway contract.
5. The contract checks product validity, payment amount, fees, and reentrancy/paused state.
6. ETH or token funds are accepted and platform/merchant balances are updated.
7. Transaction and payout records are emitted.
8. Backend/frontend records and displays payment state.

### 4.5 Pre-Transaction Risk Workflow

1. Frontend reads the destination address and user gas/value inputs.
2. It calls `/api/predict-tx-risk`.
3. Next.js spawns `polygon-ml-dataset/predict_tx.py`.
4. The script identifies the destination domain.
5. Aave uses an explicit on-chain-state advisory path.
6. Other domains load the matching scaler/model and apply a threshold.
7. The API returns probability, risk level, warning, and disclaimer.

### 4.6 Supply-Chain Workflow

1. Authorized users create shipment records.
2. Product/metadata information is uploaded or linked.
3. Shipment status and location tracking data are maintained.
4. Events and documents can be accessed through supply-chain UI routes.

## 5. Environment Configuration

Active local environment files are intentionally ignored by Git:

- `.env.local`
- `backend/.env`
- `polygon-ml-dataset/.env`
- `web3/.env`

Safe templates remain available:

- `.env.local.example`
- `backend/.env.example`

Never commit private keys, JWT secrets, database URLs, Supabase service-role keys, Pinata credentials, Alchemy keys, or Etherscan keys.

## 6. Test and Verification State

### 6.1 Verified by this working-state check

| Check | Result | Notes |
|---|---|---|
| ML integration suite | PASS, 6/6 | Model loading, domain routing, Aave handling, fallback, response schema, and metric consistency |
| Next.js production build | PASS | Build generated successfully; only dependency warnings were printed |
| Backend TypeScript build | PASS | `tsc` completed without compile errors |
| Git active env tracking | PASS | No active `.env` file is tracked |
| Git history env scan | PASS | No active env file was found in repository history |

### 6.2 Existing evidence tests

| Test | Result | Evidence |
|---|---|---|
| ML integration | PASS 6/6 | `test_ml_integration.py` |
| Revert pipeline | PASS 2/2 | EVM `callStatic` simulation |
| 10k/10,000-row audit | PASS | 0 duplicate rows/hashes/null values |
| Historical failure inspection | PASS | State-dependent historical candidates identified |
| Polygon RPC test | Historical PASS | Publicnode and 1rpc responses logged |
| Hardhat unit suite | Not present | No `*.test.js` or `*.spec.js` files in `web3/test/` |

### 6.3 Dataset State

The largest evidence dataset is 49,714 genuine Polygon transaction records, not 50,000 synthetic rows.

- Total records: 49,714
- Unique transaction hashes: 49,714
- Duplicate rows: 0
- Missing values: 0
- Overall failure rate: approximately 3.50%
- Production feature set: 3 pre-execution features

The evidence export contains the scripts, data subsets, logs, metrics, and joblib model artifacts under `report_evidence_export/`.

## 7. Build Warnings and Known Limitations

- Next.js prints an optional React Native/AsyncStorage module warning through MetaMask SDK dependencies.
- Next.js also prints dynamic dependency warnings from Tempo/Viem internals.
- The ML environment currently reports scikit-learn version inconsistency warnings because model artifacts were trained with 1.9.1 and the active runtime reports 1.8.0. The loaded prediction tests still pass, but retraining or alignment is recommended.
- Aave is a rule/state-check path rather than a standalone ML prediction because its revert behavior depends on live collateral and oracle state.
- USDC standalone training is limited by only one failure out of 9,823 records.
- No real Hardhat unit-test files are currently present.
- A live backend database and external providers are required for full end-to-end KYC, payments, and health behavior.
- Public RPC availability and third-party services may change over time.

## 8. Security Status

Active environment files contain sensitive values and are not suitable for sharing or committing. The repository uses `.gitignore` patterns for `.env*` and excludes generated dependencies/data where configured.

Because credentials were previously present in local files and may have been disclosed through chat/editor context, rotate at minimum:

- Supabase service-role and anon credentials
- Wallet/deployer private keys
- Pinata API key, secret, JWT
- Polygon RPC credentials
- Etherscan API key
- Database passwords
- JWT secrets
- Third-party KYC and notification credentials

After rotation, update local env files and redeploy affected services.

## 9. Local Setup

### Frontend

```powershell
npm install
npm run dev
```

Frontend: `http://localhost:3000`

### Backend

```powershell
cd backend
npm install
npm run dev
```

Backend: `http://localhost:4000`
Health: `http://localhost:4000/health`

### PostgreSQL

```powershell
cd backend
docker-compose up -d
npm run migrate
```

### ML test

```powershell
python test_ml_integration.py
```

### Hardhat

```powershell
cd web3
npx hardhat compile
npx hardhat test
npx hardhat node
```

Note: `npx hardhat test` currently has no unit-test files and is not a substitute for the EVM integration scripts.

## 10. Recommended Repository Rules

- Keep `.env*` ignored except explicit `.env*.example` templates.
- Use placeholder values only in example files.
- Add GitHub secret scanning and push protection.
- Add CI for Next.js build, backend build, ML tests, and Solidity compilation.
- Add real Hardhat unit tests for payment, payout, fee, pause, KYC, and access-control behavior.
- Align the Python/scikit-learn runtime version with the trained artifacts.
- Rotate exposed credentials and remove old secrets from local/shared chat history.
