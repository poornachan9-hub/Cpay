# Polygon ML Dataset Audit & Verification Description

## 1. Verified Dataset Overview

| Metric | Verified Value | Discrepancy / Observation Notes |
| :--- | :--- | :--- |
| **Primary File** | `polygon_transactions_50000.csv` | File size: 12,652,044 bytes (~12.07 MB) |
| **Verified Row Count** | **49,714** | **Discrepancy vs Filename:** Contains 49,714 rows, **not 50,000**. Data collection halted at genuine transaction boundary without synthetic duplicate padding (99.43% of nominal target). |
| **Unique Tx Hashes** | **49,714** | 100% unique transaction hashes (`df['tx_hash'].nunique() == 49714`) |
| **Duplicate Rows** | **0** | `df.duplicated().sum() == 0` |
| **Duplicate Tx Hashes** | **0** | `df['tx_hash'].duplicated().sum() == 0` |
| **Missing / Null Values** | **0** across all columns | Verified complete data integrity (`df.isnull().sum().sum() == 0`) |
| **Target Variable** | `success` | Binary: `1` = Confirmed Success, `0` = EVM Reverted/Failed |
| **Overall Class Distribution** | **Success (1): 47,974 (96.50%)**<br>**Failed (0): 1,740 (3.50%)** | Realistic Polygon mainnet failure rate (~27.5 : 1 ratio) |

---

## 2. Schema Specification & Column Definitions (14 Columns)

The dataset contains strictly verifiable on-chain fields exported from Polygon mainnet:

| # | Column Name | Data Type | Role in ML Pipeline | Description |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `tx_hash` | `string (hex)` | Identifier | Unique 32-byte Polygon transaction hash |
| 2 | `block_time` | `datetime (UTC)` | Temporal | UTC timestamp of block inclusion |
| 3 | `block_number` | `int64` | Sorting / Splitting | Polygon block height (used for chronological train/test splitting) |
| 4 | `sender` | `string (hex)` | Telemetry | Originating `from` address |
| 5 | `receiver` | `string (hex)` | Domain Routing | Destination contract `to` address (routes to domain model) |
| 6 | `value_native` | `float64` | **Feature #3 (Pre-Execution)** | Native POL (MATIC) value transferred in transaction |
| 7 | `gas_limit` | `int64` | **Feature #1 (Pre-Execution)** | Gas limit allocated by transaction submitter |
| 8 | `gas_used` | `int64` | Post-Execution Audit | Actual gas consumed (strictly excluded from ML training to avoid data leakage) |
| 9 | `gas_price_gwei` | `float64` | **Feature #2 (Pre-Execution)** | Effective gas price submitted in Gwei |
| 10 | `nonce` | `int64` | Ablation Study | Account nonce (tested in Exp 4; excluded from production models due to synthetic wallet artifacts) |
| 11 | `type` | `int64` | Constant | EIP transaction envelope type (0 in early sample, constant) |
| 12 | `success` | `int64` | **Target Label** | Ground-truth EVM status: `1` = Success, `0` = Reverted |
| 13 | `gas_fee_native` | `float64` | Post-Execution Audit | Total POL fee paid (`gas_used * gas_price`) |
| 14 | `domain` | `string` | Architecture Routing | Contract protocol category: `uniswap`, `aave`, `marketplace`, `usdt`, `usdc` |

---

## 3. Domain Distribution & Success/Failure Cross-Tabulation

| Domain Category | Contract Address | Tracked Protocol | Total Rows | Success (1) | Failed (0) | Failure Rate |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `uniswap` | `0xe592427a0aece92de3edee1f18e0157c05861564` | Uniswap V3 SwapRouter | 10,000 | 8,729 | 1,271 | **12.71%** |
| `aave` | `0x794a61358d6845594f94dc1db02a252b5b4814ad` | Aave V3 Lending Pool | 10,000 | 9,931 | 69 | **0.69%** |
| `marketplace` | `0x00000000000000adc04c56bf30ac9d3c0aaf14dc` | OpenSea Seaport 1.5 | 10,000 | 9,647 | 353 | **3.53%** |
| `usdt` | `0xc2132d05d31c914a87c6611c10748aeb04b58e8f` | Tether USD (PoS USDT) | 9,891 | 9,845 | 46 | **0.47%** |
| `usdc` | `0x3c499c542cef5e3811e1192ce70d8cc03d5c3359` | Circle Native USDC | 9,823 | 9,822 | 1 | **0.01%** |
| **TOTAL** | — | — | **49,714** | **47,974** | **1,740** | **3.50%** |

---

## 4. Directional and Protocol Interaction Audit

- **100% Incoming Calls**: All 49,714 transactions represent incoming user/contract calls directed **TO** the protocol address. Zero transactions represent outgoing contract-initiated calls.
- **Method IDs Observed in Genuine Transactions**:
  - `0xa9059cbb`: ERC-20 `transfer(address,uint256)` (USDT & USDC).
  - `0xe3ee160e`: EIP-3009 `transferWithAuthorization(...)` (USDC).
  - `0x414bf389`: `exactInputSingle((address,address,uint24,address,uint256,uint256,uint160))` (Uniswap V3).
  - `0xfd9f1e10`: `cancel(OrderComponents[])` / `fulfillOrder` (Seaport 1.5).
  - `0x69328dec`: `withdraw(address,uint256,address)` / `supply(...)` (Aave V3).

---

## 5. Other Datasets Included in Export

- `polygon_transactions_10000.csv` (2,493,733 bytes): 10,000 rows exclusively from Uniswap V3 Router. Verified: 8,729 successes, 1,271 failures (12.71%), 0 missing values, 0 duplicates.
- `polygon_transactions_1000.csv` (248,906 bytes): 1,000 rows initial baseline dataset.
