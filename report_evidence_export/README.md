# Cpay Report Evidence & ML Reproducibility Package

## Overview

This directory (`report_evidence_export/`) and its corresponding archive (`Cpay_Report_Evidence.zip`) provide the complete, empirical, and verified collection of existing test scripts, test execution logs, datasets, training scripts, evaluation metrics, model artifacts, and environment specifications for the **Cpay Decentralized Payment Gateway** and its **Polygon Transaction-Risk Machine Learning System**.

Every file in this package exists in the repository. No test results, logs, metrics, or datasets have been fabricated or artificially altered.

---

## 1. Verified Test Results & Execution Matrix

Each test script was executed in a safe, local, non-destructive environment. No live funds were broadcast, and no deployed mainnet contracts were modified.

| Test Name | File Path in Repo | Execution Command | Actual Result | Origin Type | Execution Output & Findings Summary |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **ML Integration Test Suite** | `test_ml_integration.py` | `python test_ml_integration.py` | **PASS** (6/6) | Local Integration | Verified: (1) all model & scaler files load cleanly; (2) Uniswap -> DEX RF, Seaport -> Marketplace LR, USDT -> Token RF; (3) Aave routes to non-ML path with `requires_onchain_state=True`; (4) unknown contracts route to Fallback RF; (5) prediction response schema is complete; (6) confusion matrix metrics strictly match verified 50k experiment numbers. |
| **EVM Pre-Flight Revert Pipeline Validation** | `scripts/validate_revert_pipeline.js` | `node scripts/validate_revert_pipeline.js` | **PASS** (2/2) | EVM Simulation (`callStatic` on Polygon RPC) | **Test 1 (Controlled Zero-Balance Failure)**: Sender with 0 USDT balance called `transfer` via `callStatic`. EVM reverted with `"ERC20: transfer amount exceeds balance"`. ML Token model predicted `FAILURE` (61.0% failure prob > 0.40 threshold). Verdict: `PREDICTION MATCHED REALITY`.<br>**Test 2 (Ambiguous Simulation Error)**: Handled missing revert data error correctly; output `VALIDATION INCONCLUSIVE` (preventing false matches). |
| **10k Dataset Quality & Baseline Integrity Test** | `polygon-ml-dataset/validate_10k.py` | `python polygon-ml-dataset/validate_10k.py` | **PASS** | Local Data Audit | Verified: 1,000-row baseline intact; 10,000-row dataset has 0 duplicate rows, 0 duplicate hashes, 0 missing values across all 13 columns; class distribution: 1,271 failed (12.71%), 8,729 success. |
| **Polygon RPC Endpoint Connectivity Test** | `web3/scripts/test-rpc.js` | `node web3/scripts/test-rpc.js` | **PASS** (Historical log: `web3/rpc_test.txt`) | Live RPC Query | Tested 8 public Polygon RPC URLs for `eth_blockNumber`. Verified `https://polygon-bor-rpc.publicnode.com` and `https://1rpc.io/matic` returned HTTP 200 block responses. |
| **Hardhat Smart Contract Test Suite** | `web3/test/` (Directory) | `cd web3 && npx hardhat test` | **NOT RUN / MISSING** | Local Hardhat Runner | **0 passing (1ms)**. No unit test files (`*.test.js` / `*.spec.js`) exist in the `web3/test/` directory. Solidity contract revert guards for insufficient balance, allowance, and duplicate proofs exist in `web3/contracts/CryptoPaymentGateway.sol`, but automated unit tests were not authored. |
| **Historical Failure Candidate Inspection** | `scripts/inspect_historical_failures.js` | `node scripts/inspect_historical_failures.js` | **PASS** (Recorded in `historical_failure_candidates.json`) | On-Chain History + Current EVM Simulation | Inspected 6 historical transaction failures (USDT, USDC, Uniswap, Seaport). Evaluated historical revert status vs current state simulation. Confirmed failures whose contracts succeeded on current state were state-dependent (e.g. balance was since replenished). |

---

## 2. Dataset Audit & Verification (`polygon_transactions_50000.csv`)

The dataset was independently inspected using Pandas. **Do not assume 50,000 rows based on the filename.**

### Verified Dataset Metrics
- **Exact File Path**: `polygon-ml-dataset/data/polygon_transactions_50000.csv`
- **File Size**: 12,652,044 bytes (~12.07 MB)
- **Verified Row Count**: **49,714 rows** (Not 50,000. The data collector halted at a clean block boundary to avoid synthetic duplicate padding).
- **Unique Transaction Hashes**: **49,714** (100% unique; 0 duplicate hashes).
- **Duplicate Rows**: **0** (`df.duplicated().sum() == 0`).
- **Missing / Null Values**: **0** across all 14 columns.

### Verified Schema & Pre-Execution Feature Order
1. `tx_hash` (string, unique hash)
2. `block_time` (datetime UTC)
3. `block_number` (int64)
4. `sender` (string, originating address)
5. `receiver` (string, destination address)
6. `value_native` (**Feature #3**: POL/MATIC native amount)
7. `gas_limit` (**Feature #1**: User gas limit)
8. `gas_used` (Post-execution audit only; strictly excluded from ML inputs)
9. `gas_price_gwei` (**Feature #2**: Effective gas price in Gwei)
10. `nonce` (Ablated feature; excluded from production models)
11. `type` (Envelope type; constant 0 in early sample)
12. `success` (**Target Variable**: `1` = Confirmed Success, `0` = Reverted)
13. `gas_fee_native` (Post-execution audit only)
14. `domain` (Protocol label: `uniswap`, `aave`, `marketplace`, `usdt`, `usdc`)

**Production Feature Order**: `['gas_limit', 'gas_price_gwei', 'value_native']`

### Domain Breakdown & Ground-Truth Class Distribution

| Domain | Protocol Address | Total Rows | Success (1) | Failed (0) | Failure Rate |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Uniswap** | `0xe592427a0aece92de3edee1f18e0157c05861564` (SwapRouter) | 10,000 | 8,729 | 1,271 | **12.71%** |
| **Aave** | `0x794a61358d6845594f94dc1db02a252b5b4814ad` (Pool) | 10,000 | 9,931 | 69 | **0.69%** |
| **Marketplace** | `0x00000000000000adc04c56bf30ac9d3c0aaf14dc` (Seaport 1.5) | 10,000 | 9,647 | 353 | **3.53%** |
| **USDT** | `0xc2132d05d31c914a87c6611c10748aeb04b58e8f` (Tether USD) | 9,891 | 9,845 | 46 | **0.47%** |
| **USDC** | `0x3c499c542cef5e3811e1192ce70d8cc03d5c3359` (Circle Native) | 9,823 | 9,822 | 1 | **0.01%** |
| **TOTAL** | — | **49,714** | **47,974** | **1,740** | **3.50%** |

---

## 3. Discrepancies Flagged Between Code, Models, and Metrics

In accordance with strict verification rules, the following discrepancies have been identified across the codebase:

1. **Dataset Row Count Discrepancy**:
   - Filename indicates `50000`, but verified row count is **49,714**.
   - As documented in `results_50000/collection_report.txt`, collection was terminated at 49,714 genuine mainnet transactions (99.43% of target) rather than fabricating or duplicating 286 rows.

2. **Feature Set Discrepancy (With Nonce vs Without Nonce)**:
   - In `run_50k_experiments.py` (Exp 1, 2, 3), `FULL_FEATURES` includes `nonce` (`['gas_limit', 'gas_price_gwei', 'value_native', 'nonce']`).
   - In `train_domain_models.py`, `predict_tx.py`, and `lib/mlMetricsData.js`, `nonce` was intentionally excluded (`BASE_FEATURES`), because account nonce reflects wallet history rather than intrinsic transaction risk. Exp 4B documents this ablation.

3. **Token Model Threshold Discrepancy**:
   - In `predict_tx.py` (line 163), the production default threshold for the Token Domain Model (`model_token_rf.joblib`) is set to **`0.40`**.
   - In `domain_results_final.csv`, USDT Random Forest is listed with threshold **`0.4`**.
   - In `lib/mlMetricsData.js`, the `token_rf` card lists threshold **`0.50`** (evaluating USDT+USDC combined at 0.50, yielding 0 false alarms and 75% recall).

4. **Aave Model Routing vs Standalone ML Results**:
   - In `domain_results_final.csv` and `domain_models_comparison.csv`, an ML model for Aave exists (Random Forest, yielding 42.8% recall and 75.0% precision).
   - However, in production `predict_tx.py`, Aave transactions are **explicitly intercepted and routed to a non-ML rule-based engine** (`requires_onchain_state: True`, `predicted_outcome: "STATE_CHECK_REQUIRED"`).
   - *Rationale*: Aave lending reverts depend on dynamic collateral health factor and oracle prices rather than static gas parameters (empirical proof in Exp 2 showed standard Logistic Regression missed 100% of Aave failures).

5. **USDC Standalone Trainability**:
   - In `domain_results_final.csv`, USDC has only 1 failure out of 9,823 rows (0 failures in the test set). Thus ROC-AUC is undefined (`N/A (Single Class)`).
   - In `train_domain_models.py`, USDC and USDT are merged into a single `model_token` family to ensure stable multi-class balance.

---

## 4. Complete File Inventory

| Subdirectory | File Name | Original Repository Path | Purpose in Cpay Gateway |
| :--- | :--- | :--- | :--- |
| `01_test_files/` | `test_ml_integration.py` | `test_ml_integration.py` | Targeted integration test for model loading, domain routing, schema compliance, and metric checks. |
| `01_test_files/` | `validate_revert_pipeline.js` | `scripts/validate_revert_pipeline.js` | EVM simulation script testing controlled zero-balance revert vs ML prediction. |
| `01_test_files/` | `validate_10k.py` | `polygon-ml-dataset/validate_10k.py` | Read-only dataset validation script verifying 10k transactions. |
| `01_test_files/` | `test-rpc.js` | `web3/scripts/test-rpc.js` | Network test script evaluating Polygon RPC latency and availability. |
| `01_test_files/` | `search_reproducible_failures.js`| `scripts/search_reproducible_failures.js` | Scanner script identifying reproducible on-chain transaction reverts. |
| `01_test_files/` | `inspect_historical_failures.js`| `scripts/inspect_historical_failures.js` | Simulator inspecting historical candidate transactions via `eth_call`. |
| `01_test_files/` | `fast_scan_failures.js` | `scripts/fast_scan_failures.js` | High-throughput scanner evaluating failure reproducibility across domains. |
| `01_test_files/` | `inspect_candidates.py` | `polygon-ml-dataset/inspect_candidates.py`| Python candidate analysis script for historical reverts. |
| `01_test_files/` | `hardhat.config.js` | `web3/hardhat.config.js` | Hardhat network and compiler configuration. |
| `01_test_files/` | `CryptoPaymentGateway.sol` | `web3/contracts/CryptoPaymentGateway.sol` | Solidity payment gateway contract with token transfer, allowance, and duplicate guards. |
| `02_test_execution_logs/` | `test_ml_integration_output.log` | *Generated from execution* | Actual output from running `python test_ml_integration.py` (6/6 PASS). |
| `02_test_execution_logs/` | `validate_revert_pipeline_output.log`| *Generated from execution* | Actual output from running `node scripts/validate_revert_pipeline.js` (EVM revert PASS). |
| `02_test_execution_logs/` | `validate_10k_output.log` | *Generated from execution* | Actual output from running `python polygon-ml-dataset/validate_10k.py`. |
| `02_test_execution_logs/` | `hardhat_test_output.log` | *Generated from execution* | Actual output from running `npx hardhat test` (`0 passing (1ms)`). |
| `02_test_execution_logs/` | `rpc_test.txt` | `web3/rpc_test.txt` | Actual terminal log of public Polygon RPC status codes. |
| `02_test_execution_logs/` | `deploy_output.log` | `web3/deploy_output.log` | Actual deployment log showing Polygon mainnet RPC response. |
| `02_test_execution_logs/` | `diag.txt` | `web3/diag.txt` | Hardhat RPC diagnostic stack trace. |
| `02_test_execution_logs/` | `historical_failure_candidates.json`| `polygon-ml-dataset/historical_failure_candidates.json` | Inspection report on 6 historical transactions. |
| `02_test_execution_logs/` | `reproducible_reverts.json`| `polygon-ml-dataset/reproducible_reverts.json` | JSON output of reproducible failure scans. |
| `02_test_execution_logs/` | `results_1k_experiment_summary.txt`| `polygon-ml-dataset/results/experiment_summary.txt` | Summary log of 1,000-row baseline model training. |
| `02_test_execution_logs/` | `results_10k_experiment_summary.txt`| `polygon-ml-dataset/results_10000/experiment_summary.txt`| Summary log of 10,000-row baseline model training. |
| `02_test_execution_logs/` | `collection_report.txt` | `polygon-ml-dataset/results_50000/collection_report.txt`| Full audit report on 50k dataset collection. |
| `03_datasets/` | `polygon_transactions_50000.csv` | `polygon-ml-dataset/data/polygon_transactions_50000.csv`| Cleaned, genuine 49,714-row Polygon dataset across 5 domains. |
| `03_datasets/` | `polygon_transactions_10000.csv` | `polygon-ml-dataset/data/polygon_transactions_10000.csv`| 10,000-row Uniswap dataset. |
| `03_datasets/` | `polygon_transactions_1000.csv` | `polygon-ml-dataset/data/polygon_transactions.csv` | 1,000-row initial baseline dataset. |
| `03_datasets/` | `DATASET_AUDIT_AND_DESCRIPTION.md`| *Documented from audit* | Detailed column schema, row counts, and protocol verification. |
| `04_training_and_evaluation/` | `collect_50k.py` | `polygon-ml-dataset/collect_50k.py` | Data collection script for fetching Polygon transactions. |
| `04_training_and_evaluation/` | `get_transactions.py` | `polygon-ml-dataset/get_transactions.py` | Ingestion script interfacing with Polygonscan and RPC nodes. |
| `04_training_and_evaluation/` | `run_50k_experiments.py` | `polygon-ml-dataset/run_50k_experiments.py` | 4 benchmark experiments (chronological, stratified, cross-domain, nonce ablation). |
| `04_training_and_evaluation/` | `train_domain_models.py` | `polygon-ml-dataset/train_domain_models.py` | Domain-aware training script saving `.joblib` model families. |
| `04_training_and_evaluation/` | `threshold_analysis.py` | `polygon-ml-dataset/threshold_analysis.py` | Threshold calibration script across thresholds 0.50 to 0.90. |
| `04_training_and_evaluation/` | `run_demo_optimization.py`| `polygon-ml-dataset/run_demo_optimization.py`| Interactive parameter tuning script. |
| `04_training_and_evaluation/` | `ml_experiment.py` | `polygon-ml-dataset/ml_experiment.py` | Baseline 1k/10k training and cross-validation pipeline. |
| `04_training_and_evaluation/` | `experiments_summary.csv` | `polygon-ml-dataset/results_50000/experiments_summary.csv`| Complete results matrix across all 4 benchmark experiments. |
| `04_training_and_evaluation/` | `feature_importance_primary.csv`| `polygon-ml-dataset/results_50000/feature_importance_primary.csv`| Feature importances for full feature set. |
| `04_training_and_evaluation/` | `feature_importance_no_nonce.csv`| `polygon-ml-dataset/results_50000/feature_importance_no_nonce.csv`| Feature importances for pre-execution 3-feature set. |
| `04_training_and_evaluation/` | `domain_models_comparison.csv`| `polygon-ml-dataset/results_50000/domain_models/domain_models_comparison.csv`| Head-to-head comparison table of RF vs LR across all domains. |
| `04_training_and_evaluation/` | `domain_results_final.csv` | `domain_results_final.csv` | Final domain summary metrics. |
| `04_training_and_evaluation/` | `model_comparison.csv` | `model_comparison.csv` | Extended baseline model comparison data. |
| `04_training_and_evaluation/` | `lib_mlMetricsData.js` | `lib/mlMetricsData.js` | Frontend confusion matrix definitions and verified metrics. |
| `04_training_and_evaluation/threshold_analysis/` | `all_domains_threshold_analysis.csv` + 5 files | `polygon-ml-dataset/results_50000/domain_models/threshold_analysis/*` | Domain-by-domain threshold tuning tables (Uniswap, Marketplace, Token, Aave, Fallback). |
| `04_training_and_evaluation/results_10000/` | `classification_report_*.csv` + 9 files | `polygon-ml-dataset/results_10000/*` | 10k baseline classification reports and confusion matrices. |
| `05_model_artifacts/` | `predict_tx.py` | `polygon-ml-dataset/predict_tx.py` | Production risk inference script with domain routing and thresholds. |
| `05_model_artifacts/` | `model_dex_rf.joblib` | `polygon-ml-dataset/results_50000/domain_models/model_dex_rf.joblib` | Trained Random Forest for Uniswap / DEX domain. |
| `05_model_artifacts/` | `model_dex_logistic.joblib` | `polygon-ml-dataset/results_50000/domain_models/model_dex_logistic.joblib` | Trained Logistic Regression for DEX domain. |
| `05_model_artifacts/` | `model_dex_scaler.joblib` | `polygon-ml-dataset/results_50000/domain_models/model_dex_scaler.joblib` | StandardScaler for DEX domain features. |
| `05_model_artifacts/` | `model_marketplace_logistic.joblib`| `polygon-ml-dataset/results_50000/domain_models/model_marketplace_logistic.joblib`| Trained Logistic Regression for Seaport / Marketplace. |
| `05_model_artifacts/` | `model_marketplace_rf.joblib`| `polygon-ml-dataset/results_50000/domain_models/model_marketplace_rf.joblib`| Trained Random Forest for Seaport / Marketplace. |
| `05_model_artifacts/` | `model_marketplace_scaler.joblib`| `polygon-ml-dataset/results_50000/domain_models/model_marketplace_scaler.joblib`| StandardScaler for Marketplace features. |
| `05_model_artifacts/` | `model_token_rf.joblib` | `polygon-ml-dataset/results_50000/domain_models/model_token_rf.joblib` | Trained Random Forest for USDT + USDC tokens. |
| `05_model_artifacts/` | `model_token_logistic.joblib`| `polygon-ml-dataset/results_50000/domain_models/model_token_logistic.joblib`| Trained Logistic Regression for tokens. |
| `05_model_artifacts/` | `model_token_scaler.joblib`| `polygon-ml-dataset/results_50000/domain_models/model_token_scaler.joblib`| StandardScaler for token features. |
| `05_model_artifacts/` | `model_fallback_rf.joblib` | `polygon-ml-dataset/results_50000/domain_models/model_fallback_rf.joblib` | Trained General Fallback Random Forest for unknown contracts. |
| `05_model_artifacts/` | `model_fallback_logistic.joblib`| `polygon-ml-dataset/results_50000/domain_models/model_fallback_logistic.joblib`| Trained Fallback Logistic Regression. |
| `05_model_artifacts/` | `model_fallback_scaler.joblib`| `polygon-ml-dataset/results_50000/domain_models/model_fallback_scaler.joblib`| StandardScaler for Fallback model. |
| `05_model_artifacts/` | `model_lending_rf.joblib` | `polygon-ml-dataset/results_50000/domain_models/model_lending_rf.joblib` | Trained Random Forest on Aave (limitation benchmark). |
| `05_model_artifacts/` | `model_lending_logistic.joblib`| `polygon-ml-dataset/results_50000/domain_models/model_lending_logistic.joblib`| Trained Logistic Regression on Aave. |
| `05_model_artifacts/` | `model_lending_scaler.joblib`| `polygon-ml-dataset/results_50000/domain_models/model_lending_scaler.joblib`| StandardScaler for Aave features. |
| `05_model_artifacts/` | `addresses.txt` | `polygon-ml-dataset/addresses.txt` | Registry of tracked smart contract addresses. |
| `06_environment/` | `requirements.txt` | `polygon-ml-dataset/requirements.txt` | Python dependency definition file. |
| `06_environment/` | `pip_freeze.txt` | *Exported from `.venv`* | Pinned Python packages (scikit-learn 1.9.1, pandas 3.0.6, numpy 2.5.3, joblib 1.6.0). |
| `06_environment/` | `package.json` | `package.json` | Root Next.js frontend package manifest. |
| `06_environment/` | `package-lock.json` | `package-lock.json` | Root dependency lockfile. |
| `06_environment/` | `web3_package.json` | `web3/package.json` | Web3 & Hardhat package manifest. |
| `06_environment/` | `web3_package-lock.json`| `web3/package-lock.json` | Web3 dependency lockfile. |
| `06_environment/` | `reproduction_guide.md` | *Documented from audit* | Step-by-step reproduction guide and CLI commands. |

---

## 5. Security & Secret Exclusion Verification

- **No Secrets Packaged**: All `.env` files, `.env.local` files, private keys, mnemonic phrases, and API credentials were strictly excluded from this export.
- `web3/HARDHAT_SetUp.txt` containing default mnemonic private keys was excluded from the export.
- All transaction records and smart contract addresses in `03_datasets/` represent public on-chain Polygon mainnet transaction receipts.
