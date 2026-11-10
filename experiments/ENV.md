# Environment (Phase 3 experiments)
- conda environment created from conda-forge only (`-c conda-forge --override-channels`); the Anaconda default
  channels were not used.
- Python 3.11.17; torch 2.14.1+cpu (pip, download.pytorch.org/whl/cpu); scikit-learn 1.9.1; numpy 2.4.6; scipy 1.17.1;
  pandas 3.0.6. torch threads: 2 (machine: 4 cores, ~5 GB RAM). The worker scripts of the scaled study and of
  Phases 3b–3d set `TORCH_THREADS=1`.
- Datasets: sklearn `load_breast_cancer` (569×30); OpenML id 37 `diabetes` v1 (Pima, 768×8); OpenML id 53 `heart-statlog` v1 (270×13).
  Cached in experiments/data_cache (gitignored). The full list of the 15 datasets of the scaled study is in `data.py`.
- Phase 3b additions: skl2onnx 1.20.0, onnxruntime 1.31.0, onnx 1.23.2, treelite 4.7.2, xgboost 3.2.0 (pip, same environment).
- 2026-10-14: full `pip freeze` regenerated → experiments/requirements-freeze.txt (29 packages). It matches every version
  recorded above (Python 3.11.17, torch 2.14.1+cpu, scikit-learn 1.9.1, numpy 2.4.6, scipy 1.17.1, pandas 3.0.6, skl2onnx
  1.20.0, onnxruntime 1.31.0, onnx 1.23.2, treelite 4.7.2, xgboost 3.2.0). Not previously listed: transitive dependencies
  (joblib 1.6.0, threadpoolctl 3.7.0, protobuf 7.36.2, ml_dtypes 0.6.0, sympy 1.14.0, networkx 3.6.1, …) and
  nvidia-nccl-cu12 2.32.3 (pulled in by xgboost's wheel; unused on CPU). Long runs were launched as detached worker
  scripts (tmux 3.6, system package).
