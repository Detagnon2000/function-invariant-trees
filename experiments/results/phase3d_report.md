# Phase 3d — pre-registered evaluation

N&B ratio n_test/n_train = 0.3333 (J = 5 fold-level means per dataset)

## R0 reproduction of stored H9 runs (seed 0, M1/M1h MLP+GB, 300 rows matched of 300)
max |Δ| per column: {"mae": 0.0, "mae_const": 0.0, "mae_T3": 0.0, "mae_R1_prune": 0.0, "mae_R1_prune_origtgt": 0.0, "mae_R2_merge": 0.0, "mae_R2_merge_origtgt": 0.0, "mae_R3_bornagain": 0.0, "mae_R3_bornagain_origtgt": 0.0} → **EXACT**


## H10 stability — M1* (seed 0, folds 0–4; readout chosen on validation)
| dataset | ρ_z (median ‖Δz‖ / median pairwise ‖z−z′‖) | ρ_ŷ (mean \|Δŷ\| / sd ŷ) | stable | mean ‖Δz‖ | mean \|Δŷ\| | target change mean \|Δt\| / sd t | tracking mean \|Δŷ − Δt\| |
|---|---|---|---|---|---|---|---|
| breast_cancer | 0.073 | 0.165 | True | 0.1042 | 0.01411 | 0.110 | 0.02001 |
| diabetes | 0.034 | 0.077 | True | 0.0183 | 0.00385 | 0.091 | 0.00795 |
| heart_statlog | 0.122 | 0.181 | True | 0.0929 | 0.01348 | 0.085 | 0.01630 |
| ilpd | 0.029 | 0.100 | True | 0.0269 | 0.00441 | 0.096 | 0.00861 |
| blood_transfusion | 0.019 | 0.167 | True | 0.0389 | 0.00405 | 0.047 | 0.00546 |
| mammography | 0.008 | 0.060 | True | 0.0222 | 0.00343 | 0.011 | 0.00371 |
| eeg_eye_state | 0.021 | 0.072 | True | 0.0133 | 0.00341 | 0.082 | 0.00468 |
| sick | 0.043 | 0.201 | True | 0.0909 | 0.00966 | 0.029 | 0.01007 |
| spambase | 0.087 | 0.252 | False | 0.1521 | 0.01820 | 0.058 | 0.01917 |
| banknote | 0.012 | 0.031 | True | 0.0070 | 0.00293 | 0.030 | 0.00487 |
| credit_g | 0.074 | 0.166 | True | 0.0681 | 0.00716 | 0.081 | 0.01045 |
| magic_telescope | 0.017 | 0.062 | True | 0.0187 | 0.00349 | 0.041 | 0.00460 |
| phoneme | 0.009 | 0.026 | True | 0.0116 | 0.00134 | 0.040 | 0.00288 |
| kc1 | 0.063 | 0.175 | True | 0.0817 | 0.00744 | 0.034 | 0.00810 |
| ozone_8hr | 0.022 | 0.130 | True | 0.0439 | 0.00667 | 0.031 | 0.00747 |

stable (ρ_z < 0.25 and ρ_ŷ < 0.25) on 14/15 → **H10[M1*] SUPPORTED** (primary)

## H10 stability — M1h* (seed 0, folds 0–4; readout chosen on validation)
| dataset | ρ_z (median ‖Δz‖ / median pairwise ‖z−z′‖) | ρ_ŷ (mean \|Δŷ\| / sd ŷ) | stable | mean ‖Δz‖ | mean \|Δŷ\| | target change mean \|Δt\| / sd t | tracking mean \|Δŷ − Δt\| |
|---|---|---|---|---|---|---|---|
| breast_cancer | 0.458 | 0.289 | False | 0.4904 | 0.02302 | 0.110 | 0.02646 |
| diabetes | 0.209 | 0.199 | True | 0.3148 | 0.00972 | 0.091 | 0.01223 |
| heart_statlog | 0.428 | 0.296 | False | 0.4051 | 0.02216 | 0.085 | 0.02242 |
| ilpd | 0.317 | 0.308 | False | 0.3846 | 0.01583 | 0.096 | 0.01762 |
| blood_transfusion | 0.188 | 0.222 | True | 0.3334 | 0.00617 | 0.047 | 0.00771 |
| mammography | 0.025 | 0.143 | True | 0.1994 | 0.00766 | 0.011 | 0.00784 |
| eeg_eye_state | 0.191 | 0.213 | True | 0.3154 | 0.01025 | 0.082 | 0.01248 |
| sick | 0.113 | 0.250 | False | 0.2854 | 0.01297 | 0.029 | 0.01339 |
| spambase | 0.421 | 0.375 | False | 0.5829 | 0.02540 | 0.058 | 0.02618 |
| banknote | 0.250 | 0.233 | False | 0.2588 | 0.02492 | 0.030 | 0.02536 |
| credit_g | 0.343 | 0.205 | False | 0.5018 | 0.00981 | 0.081 | 0.01246 |
| magic_telescope | 0.187 | 0.213 | True | 0.2994 | 0.01210 | 0.041 | 0.01248 |
| phoneme | 0.230 | 0.199 | True | 0.3611 | 0.00907 | 0.040 | 0.00988 |
| kc1 | 0.305 | 0.352 | False | 0.5366 | 0.01458 | 0.034 | 0.01507 |
| ozone_8hr | 0.112 | 0.230 | True | 0.3818 | 0.01287 | 0.031 | 0.01347 |

stable (ρ_z < 0.25 and ρ_ŷ < 0.25) on 7/15 → **H10[M1h*] KILLED** (secondary)

### L1 change of class-1 probability, distilled tree vs forest (per forest, then mean over forests)
| dataset | forests | exact | under M1 measures: mean over j | max over j | under M1h measures: mean over j | empirical test inputs (stored) | mean ‖Δz‖ (M1) |
|---|---|---|---|---|---|---|---|
| breast_cancer | 330 | 0.65 | 0.0462 | 0.0502 | 0.0464 | 0.0306 | 0.1042 |
| diabetes | 330 | 0.71 | 0.0286 | 0.0296 | 0.0284 | 0.0235 | 0.0183 |
| heart_statlog | 330 | 0.76 | 0.0471 | 0.0485 | 0.0462 | 0.0168 | 0.0929 |
| ilpd | 330 | 0.64 | 0.0271 | 0.0276 | 0.0270 | 0.0214 | 0.0269 |
| blood_transfusion | 330 | 0.86 | 0.0200 | 0.0204 | 0.0199 | 0.0084 | 0.0389 |
| mammography | 330 | 0.85 | 0.0149 | 0.0159 | 0.0147 | 0.0041 | 0.0222 |
| eeg_eye_state | 330 | 0.65 | 0.0294 | 0.0295 | 0.0294 | 0.0214 | 0.0133 |
| sick | 330 | 0.69 | 0.0393 | 0.0411 | 0.0392 | 0.0106 | 0.0909 |
| spambase | 330 | 0.58 | 0.0606 | 0.0660 | 0.0609 | 0.0173 | 0.1521 |
| banknote | 330 | 0.87 | 0.0146 | 0.0149 | 0.0145 | 0.0105 | 0.0070 |
| credit_g | 330 | 0.62 | 0.0421 | 0.0423 | 0.0421 | 0.0213 | 0.0681 |
| magic_telescope | 330 | 0.69 | 0.0243 | 0.0250 | 0.0245 | 0.0169 | 0.0187 |
| phoneme | 330 | 0.78 | 0.0213 | 0.0221 | 0.0210 | 0.0141 | 0.0116 |
| kc1 | 330 | 0.56 | 0.0436 | 0.0443 | 0.0434 | 0.0096 | 0.0817 |
| ozone_8hr | 330 | 0.62 | 0.0304 | 0.0309 | 0.0304 | 0.0165 | 0.0439 |

Exact rows: total mass per measure in [1.000000, 1.000000] (should be 1).
MC-vs-exact validation on 364 forests × 16 measures: mean |diff| 7.59e-04, max 1.81e-02 (MC n = 2048).
Check |Δz_(j,1)| ≤ L1_j (M1, exact rows, 3480 forests): max excess 2.36e-06 (float32 z; tolerance 1e-5).

EXPLORATORY (pooled over forests): Spearman(‖Δz‖, |Δŷ|) = 0.772; Spearman(mean_j L1_j, ‖Δz‖) = 0.902.

## M2L training check (pilot s_rel = 0.1, pilot passed = True)
runs: 375; M2L-MLP val MAE < constant on 1.00 of runs; mean probe movement 37.5; params M2L/M1 = {'banknote': 1.0, 'blood_transfusion': 1.0, 'breast_cancer': 0.999, 'credit_g': 1.0, 'diabetes': 1.0, 'eeg_eye_state': 1.0, 'heart_statlog': 0.999, 'ilpd': 1.0, 'kc1': 1.0, 'magic_telescope': 1.0, 'mammography': 0.999, 'ozone_8hr': 1.002, 'phoneme': 1.0, 'sick': 1.0, 'spambase': 1.0}

## H11: invariant model (M1*) vs learned probes (M2L*) under distillation; diff = ΔMAE(M2L*) − ΔMAE(M1*)

### H11
| dataset | mean diff | 95% CI (N&B) | p (N&B) | p Holm | positive | Holm-significant |
|---|---|---|---|---|---|---|
| breast_cancer | +0.00038 | [-0.00238, +0.00314] | 0.362 | 1 | True | False |
| diabetes | +0.00078 | [-0.00342, +0.00499] | 0.316 | 1 | True | False |
| heart_statlog | -0.00202 | [-0.00929, +0.00525] | 0.758 | 1 | False | False |
| ilpd | -0.00050 | [-0.00412, +0.00312] | 0.639 | 1 | False | False |
| blood_transfusion | -0.00016 | [-0.00294, +0.00262] | 0.56 | 1 | False | False |
| mammography | -0.00042 | [-0.00324, +0.00241] | 0.648 | 1 | False | False |
| eeg_eye_state | +0.00003 | [-0.00121, +0.00128] | 0.473 | 1 | True | False |
| sick | +0.00047 | [-0.00539, +0.00632] | 0.418 | 1 | True | False |
| spambase | +0.00278 | [-0.00724, +0.01281] | 0.242 | 1 | True | False |
| banknote | -0.00013 | [-0.00264, +0.00238] | 0.554 | 1 | False | False |
| credit_g | +0.00077 | [-0.00198, +0.00353] | 0.24 | 1 | True | False |
| magic_telescope | +0.00038 | [-0.00093, +0.00169] | 0.233 | 1 | True | False |
| phoneme | -0.00001 | [-0.00166, +0.00164] | 0.505 | 1 | False | False |
| kc1 | -0.00024 | [-0.00467, +0.00419] | 0.557 | 1 | False | False |
| ozone_8hr | +0.00034 | [-0.00128, +0.00197] | 0.296 | 1 | True | False |

positive on 8/15 (one-sided sign test p = 0.5); Holm-significant (N&B) on 0/15
**H11 INCONCLUSIVE (positive 8/15, Holm-significant 0/15)**

## H12: invariant model (M1*) vs matched controls; diff = min(ΔMAE(M4D*), ΔMAE(M5D)) − ΔMAE(M1*)

### H12
| dataset | mean diff | 95% CI (N&B) | p (N&B) | p Holm | positive | Holm-significant |
|---|---|---|---|---|---|---|
| breast_cancer | +0.00542 | [-0.00406, +0.01490] | 0.0939 | 1 | True | False |
| diabetes | +0.00267 | [-0.00371, +0.00905] | 0.155 | 1 | True | False |
| heart_statlog | +0.00240 | [-0.00247, +0.00727] | 0.122 | 1 | True | False |
| ilpd | +0.00096 | [-0.00406, +0.00597] | 0.312 | 1 | True | False |
| blood_transfusion | +0.00013 | [-0.00726, +0.00753] | 0.481 | 1 | True | False |
| mammography | +0.00223 | [-0.01030, +0.01476] | 0.324 | 1 | True | False |
| eeg_eye_state | +0.00036 | [-0.01643, +0.01716] | 0.477 | 1 | True | False |
| sick | +0.00053 | [-0.00896, +0.01002] | 0.442 | 1 | True | False |
| spambase | +0.00551 | [-0.00470, +0.01571] | 0.104 | 1 | True | False |
| banknote | +0.00758 | [-0.00078, +0.01595] | 0.0327 | 0.426 | True | False |
| credit_g | +0.00128 | [-0.00942, +0.01198] | 0.378 | 1 | True | False |
| magic_telescope | +0.00541 | [+0.00391, +0.00691] | 0.000279 | 0.00418 | True | True |
| phoneme | -0.00008 | [-0.00540, +0.00525] | 0.515 | 1 | False | False |
| kc1 | +0.00536 | [+0.00168, +0.00905] | 0.00779 | 0.109 | True | False |
| ozone_8hr | +0.00265 | [-0.01448, +0.01978] | 0.345 | 1 | True | False |

positive on 14/15 (one-sided sign test p = 0.000488); Holm-significant (N&B) on 1/15
**H12 SUPPORTED (positive 14/15, Holm-significant 1/15)**

Descriptive: mean relative ΔMAE_R3 (ΔMAE / MAE) by model: {"M1*": -0.0075, "M2L*": -0.0059, "M4*": 0.4681, "M4D*": 0.1211, "M5": 0.6907, "M5D": 0.1553}
Descriptive: mean MAE on original forests by model: {"M1*": 0.03968, "M2L*": 0.03349, "M4*": 0.04162, "M4D*": 0.04234, "M5": 0.04197, "M5D": 0.04372}

## Accuracy prediction on ORIGINAL forests (pre-registered as secondary; no verdict); diff = MAE(M2L*) − MAE(other), negative = M2L* better

### M2L* − M1*
| dataset | mean diff | 95% CI (N&B) | p (N&B) | p Holm | positive | Holm-significant |
|---|---|---|---|---|---|---|
| breast_cancer | -0.01166 | [-0.02032, -0.00300] | 0.0201 | 0.262 | False | False |
| diabetes | -0.00802 | [-0.01361, -0.00243] | 0.0164 | 0.229 | False | False |
| heart_statlog | -0.01092 | [-0.01808, -0.00376] | 0.0133 | 0.2 | False | False |
| ilpd | -0.00959 | [-0.02130, +0.00211] | 0.0851 | 0.851 | False | False |
| blood_transfusion | -0.00304 | [-0.01557, +0.00950] | 0.538 | 1 | False | False |
| mammography | -0.00658 | [-0.01596, +0.00280] | 0.123 | 0.862 | False | False |
| eeg_eye_state | -0.00527 | [-0.01374, +0.00321] | 0.16 | 0.957 | False | False |
| sick | -0.00237 | [-0.01013, +0.00538] | 0.443 | 1 | False | False |
| spambase | -0.00994 | [-0.02279, +0.00291] | 0.0983 | 0.851 | False | False |
| banknote | -0.00771 | [-0.02542, +0.01000] | 0.293 | 1 | False | False |
| credit_g | -0.00472 | [-0.01529, +0.00586] | 0.283 | 1 | False | False |
| magic_telescope | -0.00658 | [-0.01329, +0.00013] | 0.0528 | 0.581 | False | False |
| phoneme | -0.00270 | [-0.00613, +0.00072] | 0.0937 | 0.851 | False | False |
| kc1 | -0.00086 | [-0.00784, +0.00613] | 0.751 | 1 | False | False |
| ozone_8hr | -0.00299 | [-0.00579, -0.00018] | 0.0417 | 0.501 | False | False |

positive on 0/15 (one-sided sign test p = 1); Holm-significant (N&B) on 0/15
M2L* lower MAE than M1* on 15/15 (sign); two-sided Holm-significant differences 0/15

### M2L* − M4*
| dataset | mean diff | 95% CI (N&B) | p (N&B) | p Holm | positive | Holm-significant |
|---|---|---|---|---|---|---|
| breast_cancer | -0.01018 | [-0.02100, +0.00064] | 0.0593 | 0.617 | False | False |
| diabetes | -0.00999 | [-0.01977, -0.00020] | 0.0472 | 0.567 | False | False |
| heart_statlog | -0.00840 | [-0.01723, +0.00042] | 0.0574 | 0.617 | False | False |
| ilpd | -0.00845 | [-0.02747, +0.01058] | 0.285 | 0.821 | False | False |
| blood_transfusion | -0.00612 | [-0.01726, +0.00502] | 0.202 | 0.821 | False | False |
| mammography | -0.01016 | [-0.01495, -0.00537] | 0.00415 | 0.0622 | False | False |
| eeg_eye_state | -0.00605 | [-0.01241, +0.00032] | 0.0577 | 0.617 | False | False |
| sick | -0.00706 | [-0.01650, +0.00238] | 0.106 | 0.652 | False | False |
| spambase | +0.00334 | [-0.01178, +0.01846] | 0.573 | 0.821 | True | False |
| banknote | -0.01793 | [-0.03362, -0.00225] | 0.0337 | 0.439 | False | False |
| credit_g | -0.00735 | [-0.01664, +0.00194] | 0.0931 | 0.652 | False | False |
| magic_telescope | -0.01318 | [-0.02691, +0.00055] | 0.0561 | 0.617 | False | False |
| phoneme | -0.01446 | [-0.02432, -0.00460] | 0.0152 | 0.213 | False | False |
| kc1 | +0.00249 | [-0.00158, +0.00656] | 0.164 | 0.821 | True | False |
| ozone_8hr | -0.00845 | [-0.02231, +0.00542] | 0.166 | 0.821 | False | False |

positive on 2/15 (one-sided sign test p = 1); Holm-significant (N&B) on 0/15
M2L* lower MAE than M4* on 13/15 (sign); two-sided Holm-significant differences 0/15

## Summary
- R0: EXACT
- H10[M1*]: SUPPORTED (14/15)
- H10[M1h*]: KILLED (7/15)
- H11: INCONCLUSIVE (positive 8/15, Holm-significant 0/15)
- H12: SUPPORTED (positive 14/15, Holm-significant 1/15)
