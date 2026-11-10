
### task=cross dataset=breast_cancer  (n runs per model: {'M1x': 5, 'M4x': 5, 'M5x': 5})
| model | MAE mean ± sd [95% CI] | const-MAE | Spearman mean ± sd | R² mean | inv (tree-wise) max | inv (transfer) max | AUROC pos/neg | wall s/run |
|---|---|---|---|---|---|---|---|---|
| M1x | 0.2911 ± 0.0103 [0.2824, 0.2999] | 0.1622 | -0.439 ± 0.097 | -8.959 | nan | nan | nan | 89.9 |
| M4x | 0.1763 ± 0.0018 [0.1748, 0.1777] | 0.1622 | 0.180 ± 0.012 | -2.625 | nan | nan | nan | 0.9 |
| M5x | 0.2202 ± 0.0236 [0.1983, 0.2402] | 0.1622 | 0.009 ± 0.081 | -4.657 | nan | nan | nan | 17.1 |
- paired MAE(M1x) − MAE(M4x) = +0.1148 (sd 0.0106, n=5), Wilcoxon p=0.0625
- paired MAE(M1x) − MAE(M5x) = +0.0709 (sd 0.0181, n=5), Wilcoxon p=0.0625

### task=cross dataset=diabetes  (n runs per model: {'M1x': 5, 'M4x': 5, 'M5x': 5})
| model | MAE mean ± sd [95% CI] | const-MAE | Spearman mean ± sd | R² mean | inv (tree-wise) max | inv (transfer) max | AUROC pos/neg | wall s/run |
|---|---|---|---|---|---|---|---|---|
| M1x | 0.0485 ± 0.0032 [0.0455, 0.0513] | 0.0976 | 0.394 ± 0.045 | -0.507 | nan | nan | nan | 80.9 |
| M4x | 0.0725 ± 0.0008 [0.0718, 0.0733] | 0.0976 | 0.352 ± 0.030 | -1.017 | nan | nan | nan | 0.9 |
| M5x | 0.0708 ± 0.0014 [0.0696, 0.0721] | 0.0976 | 0.115 ± 0.167 | -0.993 | nan | nan | nan | 19.4 |
- paired MAE(M1x) − MAE(M4x) = -0.0241 (sd 0.0037, n=5), Wilcoxon p=0.0625
- paired MAE(M1x) − MAE(M5x) = -0.0224 (sd 0.0023, n=5), Wilcoxon p=0.0625

### task=cross dataset=heart_statlog  (n runs per model: {'M1x': 5, 'M4x': 5, 'M5x': 5})
| model | MAE mean ± sd [95% CI] | const-MAE | Spearman mean ± sd | R² mean | inv (tree-wise) max | inv (transfer) max | AUROC pos/neg | wall s/run |
|---|---|---|---|---|---|---|---|---|
| M1x | 0.0651 ± 0.0007 [0.0645, 0.0657] | 0.0713 | 0.352 ± 0.015 | 0.066 | nan | nan | nan | 80.2 |
| M4x | 0.0721 ± 0.0008 [0.0716, 0.0729] | 0.0713 | 0.334 ± 0.011 | -0.291 | nan | nan | nan | 0.8 |
| M5x | 0.0741 ± 0.0039 [0.0714, 0.0781] | 0.0713 | 0.094 ± 0.117 | -0.235 | nan | nan | nan | 18.7 |
- paired MAE(M1x) − MAE(M4x) = -0.0071 (sd 0.0013, n=5), Wilcoxon p=0.0625
- paired MAE(M1x) − MAE(M5x) = -0.0090 (sd 0.0035, n=5), Wilcoxon p=0.0625

### task=data dataset=breast_cancer  (n runs per model: {'M2b': 25})
| model | MAE mean ± sd [95% CI] | const-MAE | Spearman mean ± sd | R² mean | inv (tree-wise) max | inv (transfer) max | AUROC pos/neg | wall s/run |
|---|---|---|---|---|---|---|---|---|
| M2b | 0.0361 ± 0.0067 [0.0335, 0.0388] | 0.0802 | 0.805 ± 0.072 | 0.698 | 0.00e+00 | 0.00e+00 | 0.880 | 1.0 |

### task=data dataset=diabetes  (n runs per model: {'M2b': 25})
| model | MAE mean ± sd [95% CI] | const-MAE | Spearman mean ± sd | R² mean | inv (tree-wise) max | inv (transfer) max | AUROC pos/neg | wall s/run |
|---|---|---|---|---|---|---|---|---|
| M2b | 0.0238 ± 0.0041 [0.0222, 0.0254] | 0.0469 | 0.809 ± 0.076 | 0.712 | 0.00e+00 | 0.00e+00 | 0.877 | 1.0 |

### task=data dataset=heart_statlog  (n runs per model: {'M2b': 25})
| model | MAE mean ± sd [95% CI] | const-MAE | Spearman mean ± sd | R² mean | inv (tree-wise) max | inv (transfer) max | AUROC pos/neg | wall s/run |
|---|---|---|---|---|---|---|---|---|
| M2b | 0.0384 ± 0.0035 [0.0370, 0.0397] | 0.0678 | 0.766 ± 0.067 | 0.628 | 0.00e+00 | 0.00e+00 | 0.826 | 0.9 |

### task=within dataset=breast_cancer  (n runs per model: {'M1': 25, 'M1nl': 25, 'M2a': 25, 'M4': 25, 'M5': 25})
| model | MAE mean ± sd [95% CI] | const-MAE | Spearman mean ± sd | R² mean | inv (tree-wise) max | inv (transfer) max | AUROC pos/neg | wall s/run |
|---|---|---|---|---|---|---|---|---|
| M1 | 0.0600 ± 0.0075 [0.0570, 0.0627] | 0.0802 | 0.472 ± 0.187 | 0.186 | 9.72e-06 | 2.19e-06 | 0.990 | 28.9 |
| M1nl | 0.0615 ± 0.0067 [0.0590, 0.0642] | 0.0802 | 0.392 ± 0.211 | 0.077 | 6.63e-07 | 8.03e-01 | 0.908 | 29.7 |
| M2a | 0.0499 ± 0.0087 [0.0466, 0.0533] | 0.0802 | 0.679 ± 0.126 | 0.445 | 0.00e+00 | 0.00e+00 | 0.842 | 0.6 |
| M4 | 0.0519 ± 0.0045 [0.0501, 0.0536] | 0.0802 | 0.628 ± 0.122 | 0.423 | 2.30e+00 | 1.51e+00 | 0.093 | 0.5 |
| M5 | 0.0578 ± 0.0146 [0.0523, 0.0635] | 0.0802 | 0.460 ± 0.171 | 0.241 | 1.25e+01 | 2.48e+00 | 0.194 | 7.8 |
- paired MAE(M1) − MAE(M1nl) = -0.0015 (sd 0.0094, n=25), Wilcoxon p=0.508
- paired MAE(M1) − MAE(M2a) = +0.0102 (sd 0.0089, n=25), Wilcoxon p=1.23e-05
- paired MAE(M1) − MAE(M4) = +0.0081 (sd 0.0075, n=25), Wilcoxon p=5.39e-05
- paired MAE(M1) − MAE(M5) = +0.0022 (sd 0.0152, n=25), Wilcoxon p=0.191

### task=within dataset=diabetes  (n runs per model: {'M1': 25, 'M1nl': 25, 'M2a': 25, 'M4': 25, 'M5': 25})
| model | MAE mean ± sd [95% CI] | const-MAE | Spearman mean ± sd | R² mean | inv (tree-wise) max | inv (transfer) max | AUROC pos/neg | wall s/run |
|---|---|---|---|---|---|---|---|---|
| M1 | 0.0359 ± 0.0052 [0.0339, 0.0379] | 0.0469 | 0.619 ± 0.130 | 0.225 | 2.31e-05 | 5.58e-06 | 0.999 | 26.5 |
| M1nl | 0.0441 ± 0.0074 [0.0412, 0.0469] | 0.0469 | 0.257 ± 0.306 | 0.090 | 9.30e-07 | 5.08e-01 | 0.840 | 23.1 |
| M2a | 0.0340 ± 0.0074 [0.0311, 0.0370] | 0.0469 | 0.663 ± 0.116 | 0.328 | 0.00e+00 | 0.00e+00 | 0.841 | 0.6 |
| M4 | 0.0422 ± 0.0056 [0.0402, 0.0445] | 0.0469 | 0.544 ± 0.069 | -0.085 | 4.32e+00 | 4.66e+00 | 0.158 | 0.5 |
| M5 | 0.0442 ± 0.0055 [0.0421, 0.0464] | 0.0469 | 0.389 ± 0.178 | 0.012 | 4.59e+00 | 2.00e+00 | 0.228 | 5.6 |
- paired MAE(M1) − MAE(M1nl) = -0.0082 (sd 0.0067, n=25), Wilcoxon p=2.66e-05
- paired MAE(M1) − MAE(M2a) = +0.0018 (sd 0.0072, n=25), Wilcoxon p=0.353
- paired MAE(M1) − MAE(M4) = -0.0063 (sd 0.0080, n=25), Wilcoxon p=0.0013
- paired MAE(M1) − MAE(M5) = -0.0084 (sd 0.0062, n=25), Wilcoxon p=5.96e-07

### task=within dataset=heart_statlog  (n runs per model: {'M1': 25, 'M1nl': 25, 'M2a': 25, 'M4': 25, 'M5': 25})
| model | MAE mean ± sd [95% CI] | const-MAE | Spearman mean ± sd | R² mean | inv (tree-wise) max | inv (transfer) max | AUROC pos/neg | wall s/run |
|---|---|---|---|---|---|---|---|---|
| M1 | 0.0617 ± 0.0088 [0.0583, 0.0648] | 0.0678 | 0.447 ± 0.112 | 0.087 | 4.14e-05 | 5.62e-06 | 0.995 | 8.8 |
| M1nl | 0.0633 ± 0.0077 [0.0604, 0.0664] | 0.0678 | 0.217 ± 0.284 | 0.057 | 1.51e-06 | 8.13e-01 | 0.869 | 11.6 |
| M2a | 0.0483 ± 0.0042 [0.0467, 0.0500] | 0.0678 | 0.658 ± 0.100 | 0.411 | 0.00e+00 | 0.00e+00 | 0.852 | 0.5 |
| M4 | 0.0449 ± 0.0049 [0.0430, 0.0467] | 0.0678 | 0.692 ± 0.056 | 0.414 | 2.49e+00 | 1.82e+00 | 0.136 | 0.5 |
| M5 | 0.0603 ± 0.0060 [0.0579, 0.0627] | 0.0678 | 0.420 ± 0.174 | 0.080 | 2.53e+00 | 1.67e+00 | 0.227 | 3.9 |
- paired MAE(M1) − MAE(M1nl) = -0.0017 (sd 0.0078, n=25), Wilcoxon p=0.287
- paired MAE(M1) − MAE(M2a) = +0.0133 (sd 0.0093, n=25), Wilcoxon p=5.96e-07
- paired MAE(M1) − MAE(M4) = +0.0168 (sd 0.0061, n=25), Wilcoxon p=5.96e-08
- paired MAE(M1) − MAE(M5) = +0.0014 (sd 0.0082, n=25), Wilcoxon p=0.353

### Run times (s)
              mean     sum  count
task   model                     
cross  M1x    83.7  1255.0     15
       M4x     0.9    12.9     15
       M5x    18.4   275.9     15
data   M2b     1.0    72.2     75
within M1     21.4  1602.4     75
       M1nl   21.5  1609.4     75
       M2a     0.6    43.2     75
       M4      0.5    36.4     75
       M5      5.7   430.5     75
