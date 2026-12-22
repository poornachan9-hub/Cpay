# System Reproduction Guide

This guide provides exact, step-by-step instructions to reproduce all tests, data validations, training runs, threshold analyses, and inference pipelines for the Cpay Polygon Transaction-Risk ML System.

---

## 1. Environment Requirements

- **Python**: Version 3.10, 3.11, or 3.12 (tested on 3.12 / Windows x64)
- **Node.js**: Version 18+ or 20 LTS (tested on Node v20)
- **Virtual Environment**: Recommended to avoid dependency conflicts

### Setting Up Python Environment
```bash
# 1. Create and activate a Python virtual environment
python -m venv .venv
# On Windows PowerShell:
.\.venv\Scripts\Activate.ps1
# On Linux/macOS:
# source .venv/bin/activate

# 2. Install dependencies
pip install -r requirements.txt
# Alternatively, install exact pinned versions:
pip install -r pip_freeze.txt
```

### Setting Up Node.js Environment
```bash
# In the project root:
npm install

# In the web3 directory (for Hardhat):
cd web3
npm install
cd ..
```

---

## 2. Test Execution Commands

### A. Run Targeted ML Integration Tests (Local Test Suite)
Validates model artifact loading, domain routing, non-ML fallback for Aave, schema compliance, and confusion matrix data integrity.
```bash
python 01_test_files/test_ml_integration.py
```
*Expected Result*: 6/6 tests PASS.

### B. Run EVM Pre-Flight Revert Pipeline Validation (EVM Simulation Test)
Compares pre-execution ML inference against real-time EVM static call simulation (`callStatic.transfer`) on Polygon mainnet via public RPC. No funds spent; no transactions broadcast.
```bash
node 01_test_files/validate_revert_pipeline.js
```
*Expected Result*:
- Test 1 (Zero-balance USDT transfer): EVM status `REVERTED` (`ERC20: transfer amount exceeds balance`); ML predicts `FAILURE` (61.0% failure prob > 0.40 threshold). Verdict: `PREDICTION MATCHED REALITY`.
- Test 2 (Ambiguous RPC missing revert data): Correctly caught as `VALIDATION INCONCLUSIVE`.

### C. Run Dataset Quality & Baseline Integrity Test
Validates that `polygon_transactions_10000.csv` and `polygon_transactions.csv` remain intact.
```bash
python 01_test_files/validate_10k.py
```
*Expected Result*: 10,000 rows, 0 duplicates, 0 missing values, 1,271 failures (12.71%).

### D. Run Polygon RPC Endpoint Connectivity Test
Tests connectivity across public Polygon RPC endpoints.
```bash
node 01_test_files/test-rpc.js
```

### E. Run Hardhat Smart Contract Tests
```bash
cd web3
npx hardhat test
```
*Verified Status*: Returns `0 passing (0ms)`. Formal unit tests in `web3/test/` do not exist in the repository; smart contract verification was historically executed through deployment scripts and RPC simulations.

---

## 3. Dataset Audit & Inspection Command

To inspect and verify the 49,714-row Polygon dataset without external dependencies:
```bash
python -c "
import pandas as pd
df = pd.read_csv('03_datasets/polygon_transactions_50000.csv')
print('Row count:', len(df))
print('Unique txs:', df['tx_hash'].nunique())
print('Duplicates:', df.duplicated().sum())
print('Missing values:', df.isnull().sum().sum())
print('\nLabel distribution:\n', df['success'].value_counts())
print('\nDomain distribution:\n', df['domain'].value_counts())
"
```

---

## 4. ML Experiment & Model Training Commands

### A. Reproduce the 4 Core 50k Experiments
Runs:
1. Naive Global Chronological Split (80/20)
2. Primary Domain-Stratified Chronological Split (Overall + Per-Domain)
3. Cross-Domain Generalization (Train: 4 domains, Test: Marketplace)
4. Nonce Ablation Study (Primary split with vs. without nonce)
```bash
python 04_training_and_evaluation/run_50k_experiments.py
```
*Outputs*: Saves `experiments_summary.csv`, `feature_importance_primary.csv`, and `feature_importance_no_nonce.csv`.

### B. Reproduce Domain-Specific Model Training
Trains the 5 production model families using strictly pre-execution features (`gas_limit`, `gas_price_gwei`, `value_native`) with 80/20 chronological splits:
1. DEX Model (Uniswap V3)
2. Marketplace Model (Seaport 1.5)
3. Lending Model (Aave V3 — limitation proof)
4. Token Model (USDT + USDC)
5. Fallback General Model (All domains pooled)
```bash
python 04_training_and_evaluation/train_domain_models.py
```
*Outputs*: Generates all `.joblib` model and scaler files and `domain_models_comparison.csv`.

### C. Reproduce Threshold Calibration Analysis
Evaluates domain models across failure thresholds (0.50, 0.60, 0.70, 0.80, 0.90) to minimize false alarms while maintaining failure recall.
```bash
python 04_training_and_evaluation/threshold_analysis.py
```
*Outputs*: Generates CSV threshold reports in `threshold_analysis/`.

---

## 5. Production Prediction / Inference Command

Run single-transaction pre-execution risk prediction:
```bash
python 05_model_artifacts/predict_tx.py --to 0xe592427a0aece92de3edee1f18e0157c05861564 --gas-limit 150000 --gas-price 35.0 --value 0.0
```
Or via stdin JSON payload:
```bash
echo '{"to": "0xc2132d05d31c914a87c6611c10748aeb04b58e8f", "gas_limit": 65000, "gas_price_gwei": 35.0, "value_native": 0.0}' | python 05_model_artifacts/predict_tx.py
```
