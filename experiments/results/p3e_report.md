# POST-HOC capacity-matched comparison (not pre-registered; no verdicts)

N&B ratio n_test/n_train = 0.3333; J = 5 fold means (each the mean over 5 seeds); two-sided; Holm over 15 datasets.
Informative embedding dimensions: M1 with J measures has J (z_(j,0) = 1 − z_(j,1)); M2L with P probes has P.

Parameters (median per model): {"M1-16*": 8897, "M2L-16*": 7840, "M1-32*": 12353, "M2L-32*": 8892}

## Mean MAE on original forests and ΔMAE under distillation (R3), per dataset (mean over fold means)

| dataset | MAE M1-16* | MAE M2L-16* | MAE M1-32* | MAE M2L-32* | ΔMAE M1-16* | ΔMAE M2L-16* | ΔMAE M1-32* | ΔMAE M2L-32* |
|---|---|---|---|---|---|---|---|---|
| breast_cancer | 0.0513 | 0.0443 | 0.0524 | 0.0396 | -0.0002 | +0.0007 | +0.0005 | +0.0002 |
| diabetes | 0.0360 | 0.0291 | 0.0359 | 0.0280 | -0.0008 | -0.0004 | -0.0006 | -0.0000 |
| heart_statlog | 0.0552 | 0.0457 | 0.0556 | 0.0443 | +0.0002 | -0.0017 | -0.0005 | -0.0018 |
| ilpd | 0.0390 | 0.0324 | 0.0392 | 0.0294 | +0.0002 | +0.0003 | +0.0004 | -0.0003 |
| blood_transfusion | 0.0297 | 0.0266 | 0.0290 | 0.0266 | +0.0004 | -0.0001 | +0.0010 | +0.0002 |
| mammography | 0.0246 | 0.0190 | 0.0242 | 0.0180 | +0.0007 | -0.0002 | +0.0006 | +0.0003 |
| eeg_eye_state | 0.0352 | 0.0318 | 0.0356 | 0.0299 | -0.0012 | -0.0012 | -0.0016 | -0.0012 |
| sick | 0.0326 | 0.0304 | 0.0311 | 0.0303 | +0.0003 | +0.0002 | +0.0014 | +0.0008 |
| spambase | 0.0557 | 0.0478 | 0.0546 | 0.0458 | -0.0040 | -0.0011 | -0.0037 | -0.0012 |
| banknote | 0.0484 | 0.0428 | 0.0480 | 0.0407 | -0.0002 | +0.0001 | +0.0002 | -0.0004 |
| credit_g | 0.0400 | 0.0356 | 0.0380 | 0.0353 | -0.0012 | +0.0003 | -0.0014 | -0.0004 |
| magic_telescope | 0.0392 | 0.0320 | 0.0387 | 0.0326 | -0.0006 | -0.0004 | -0.0007 | -0.0002 |
| phoneme | 0.0297 | 0.0304 | 0.0293 | 0.0270 | -0.0005 | -0.0002 | -0.0005 | -0.0005 |
| kc1 | 0.0426 | 0.0402 | 0.0422 | 0.0418 | +0.0004 | +0.0006 | -0.0002 | +0.0001 |
| ozone_8hr | 0.0360 | 0.0355 | 0.0360 | 0.0331 | -0.0003 | -0.0003 | -0.0002 | +0.0000 |
| **mean** | 0.0397 | 0.0349 | 0.0393 | 0.0335 | -0.0005 | -0.0002 | -0.0004 | -0.0003 |

### MAE on original forests: M2L-16* − M1-16* (matched at 16 informative dimensions); negative = M2L-16* lower
| dataset | mean diff | 95% CI (N&B) | p | p Holm |
|---|---|---|---|---|
| breast_cancer | -0.00703 | [-0.01371, -0.00036] | 0.043 | 0.603 |
| diabetes | -0.00688 | [-0.01371, -0.00005] | 0.049 | 0.637 |
| heart_statlog | -0.00946 | [-0.01758, -0.00134] | 0.0318 | 0.477 |
| ilpd | -0.00655 | [-0.01438, +0.00127] | 0.0806 | 0.887 |
| blood_transfusion | -0.00310 | [-0.01283, +0.00662] | 0.426 | 1 |
| mammography | -0.00553 | [-0.01358, +0.00252] | 0.129 | 1 |
| eeg_eye_state | -0.00345 | [-0.01206, +0.00516] | 0.328 | 1 |
| sick | -0.00229 | [-0.01305, +0.00848] | 0.587 | 1 |
| spambase | -0.00794 | [-0.02077, +0.00489] | 0.161 | 1 |
| banknote | -0.00565 | [-0.01937, +0.00807] | 0.317 | 1 |
| credit_g | -0.00440 | [-0.01119, +0.00238] | 0.146 | 1 |
| magic_telescope | -0.00721 | [-0.01495, +0.00054] | 0.0611 | 0.733 |
| phoneme | +0.00071 | [-0.00908, +0.01050] | 0.849 | 1 |
| kc1 | -0.00240 | [-0.00801, +0.00320] | 0.3 | 1 |
| ozone_8hr | -0.00054 | [-0.00472, +0.00363] | 0.736 | 1 |

M2L-16* lower on 14/15 (sign test, two-sided p = 0.000977); Holm-significant: 0/15

### MAE on original forests: M2L-32* − M1-32* (matched at 32); negative = M2L-32* lower
| dataset | mean diff | 95% CI (N&B) | p | p Holm |
|---|---|---|---|---|
| breast_cancer | -0.01272 | [-0.02031, -0.00513] | 0.00964 | 0.125 |
| diabetes | -0.00793 | [-0.01217, -0.00369] | 0.00657 | 0.0919 |
| heart_statlog | -0.01127 | [-0.01943, -0.00311] | 0.0185 | 0.222 |
| ilpd | -0.00982 | [-0.02341, +0.00378] | 0.115 | 1 |
| blood_transfusion | -0.00239 | [-0.01382, +0.00905] | 0.593 | 1 |
| mammography | -0.00623 | [-0.01524, +0.00279] | 0.128 | 1 |
| eeg_eye_state | -0.00562 | [-0.01491, +0.00366] | 0.168 | 1 |
| sick | -0.00083 | [-0.01236, +0.01070] | 0.852 | 1 |
| spambase | -0.00883 | [-0.01894, +0.00128] | 0.0723 | 0.796 |
| banknote | -0.00734 | [-0.02709, +0.01242] | 0.361 | 1 |
| credit_g | -0.00275 | [-0.01331, +0.00780] | 0.509 | 1 |
| magic_telescope | -0.00607 | [-0.01465, +0.00250] | 0.121 | 1 |
| phoneme | -0.00226 | [-0.00641, +0.00189] | 0.205 | 1 |
| kc1 | -0.00040 | [-0.00843, +0.00763] | 0.896 | 1 |
| ozone_8hr | -0.00291 | [-0.00434, -0.00148] | 0.00483 | 0.0724 |

M2L-32* lower on 15/15 (sign test, two-sided p = 6.1e-05); Holm-significant: 0/15

### MAE on original forests: M1-32* − M1-16* (M1 capacity effect); negative = M1-32* lower
| dataset | mean diff | 95% CI (N&B) | p | p Holm |
|---|---|---|---|---|
| breast_cancer | +0.00106 | [-0.00499, +0.00710] | 0.653 | 1 |
| diabetes | -0.00009 | [-0.00368, +0.00349] | 0.946 | 1 |
| heart_statlog | +0.00035 | [-0.00357, +0.00426] | 0.817 | 1 |
| ilpd | +0.00022 | [-0.00318, +0.00362] | 0.865 | 1 |
| blood_transfusion | -0.00065 | [-0.00231, +0.00101] | 0.338 | 1 |
| mammography | -0.00035 | [-0.00148, +0.00077] | 0.433 | 1 |
| eeg_eye_state | +0.00036 | [-0.00194, +0.00265] | 0.689 | 1 |
| sick | -0.00155 | [-0.00625, +0.00316] | 0.413 | 1 |
| spambase | -0.00111 | [-0.00698, +0.00477] | 0.629 | 1 |
| banknote | -0.00037 | [-0.00486, +0.00412] | 0.83 | 1 |
| credit_g | -0.00196 | [-0.00452, +0.00059] | 0.0996 | 1 |
| magic_telescope | -0.00051 | [-0.00462, +0.00361] | 0.75 | 1 |
| phoneme | -0.00044 | [-0.00238, +0.00150] | 0.562 | 1 |
| kc1 | -0.00046 | [-0.00216, +0.00125] | 0.499 | 1 |
| ozone_8hr | -0.00007 | [-0.00276, +0.00261] | 0.942 | 1 |

M1-32* lower on 11/15 (sign test, two-sided p = 0.118); Holm-significant: 0/15

### MAE on original forests: M2L-32* − M2L-16* (M2L capacity effect); negative = M2L-32* lower
| dataset | mean diff | 95% CI (N&B) | p | p Holm |
|---|---|---|---|---|
| breast_cancer | -0.00463 | [-0.00836, -0.00090] | 0.0262 | 0.392 |
| diabetes | -0.00114 | [-0.00363, +0.00134] | 0.271 | 1 |
| heart_statlog | -0.00146 | [-0.00661, +0.00368] | 0.475 | 1 |
| ilpd | -0.00304 | [-0.00887, +0.00278] | 0.221 | 1 |
| blood_transfusion | +0.00007 | [-0.00525, +0.00538] | 0.973 | 1 |
| mammography | -0.00105 | [-0.00273, +0.00062] | 0.156 | 1 |
| eeg_eye_state | -0.00181 | [-0.00629, +0.00266] | 0.324 | 1 |
| sick | -0.00009 | [-0.00739, +0.00721] | 0.975 | 1 |
| spambase | -0.00199 | [-0.00862, +0.00463] | 0.45 | 1 |
| banknote | -0.00206 | [-0.00663, +0.00251] | 0.279 | 1 |
| credit_g | -0.00031 | [-0.00694, +0.00631] | 0.902 | 1 |
| magic_telescope | +0.00063 | [-0.00709, +0.00834] | 0.833 | 1 |
| phoneme | -0.00342 | [-0.01419, +0.00736] | 0.429 | 1 |
| kc1 | +0.00155 | [-0.00375, +0.00685] | 0.463 | 1 |
| ozone_8hr | -0.00244 | [-0.00558, +0.00070] | 0.0971 | 1 |

M2L-32* lower on 12/15 (sign test, two-sided p = 0.0352); Holm-significant: 0/15

### MAE on original forests: M2L-32* − M1-16* (original Phase 3d comparison (reference)); negative = M2L-32* lower
| dataset | mean diff | 95% CI (N&B) | p | p Holm |
|---|---|---|---|---|
| breast_cancer | -0.01166 | [-0.02032, -0.00300] | 0.0201 | 0.262 |
| diabetes | -0.00802 | [-0.01361, -0.00243] | 0.0164 | 0.229 |
| heart_statlog | -0.01092 | [-0.01808, -0.00376] | 0.0133 | 0.2 |
| ilpd | -0.00959 | [-0.02130, +0.00211] | 0.0851 | 0.851 |
| blood_transfusion | -0.00304 | [-0.01557, +0.00950] | 0.538 | 1 |
| mammography | -0.00658 | [-0.01596, +0.00280] | 0.123 | 0.862 |
| eeg_eye_state | -0.00527 | [-0.01374, +0.00321] | 0.16 | 0.957 |
| sick | -0.00237 | [-0.01013, +0.00538] | 0.443 | 1 |
| spambase | -0.00994 | [-0.02279, +0.00291] | 0.0983 | 0.851 |
| banknote | -0.00771 | [-0.02542, +0.01000] | 0.293 | 1 |
| credit_g | -0.00472 | [-0.01529, +0.00586] | 0.283 | 1 |
| magic_telescope | -0.00658 | [-0.01329, +0.00013] | 0.0528 | 0.581 |
| phoneme | -0.00270 | [-0.00613, +0.00072] | 0.0937 | 0.851 |
| kc1 | -0.00086 | [-0.00784, +0.00613] | 0.751 | 1 |
| ozone_8hr | -0.00299 | [-0.00579, -0.00018] | 0.0417 | 0.501 |

M2L-32* lower on 15/15 (sign test, two-sided p = 6.1e-05); Holm-significant: 0/15

### ΔMAE under distillation: M2L-16* − M1-16* (matched at 16 informative dimensions); negative = M2L-16* lower
| dataset | mean diff | 95% CI (N&B) | p | p Holm |
|---|---|---|---|---|
| breast_cancer | +0.00084 | [-0.00351, +0.00520] | 0.62 | 1 |
| diabetes | +0.00043 | [-0.00269, +0.00354] | 0.724 | 1 |
| heart_statlog | -0.00191 | [-0.00854, +0.00471] | 0.468 | 1 |
| ilpd | +0.00008 | [-0.00155, +0.00171] | 0.902 | 1 |
| blood_transfusion | -0.00053 | [-0.00358, +0.00251] | 0.652 | 1 |
| mammography | -0.00085 | [-0.00393, +0.00223] | 0.487 | 1 |
| eeg_eye_state | -0.00001 | [-0.00141, +0.00139] | 0.987 | 1 |
| sick | -0.00008 | [-0.00722, +0.00707] | 0.978 | 1 |
| spambase | +0.00289 | [-0.00462, +0.01040] | 0.345 | 1 |
| banknote | +0.00036 | [-0.00343, +0.00415] | 0.806 | 1 |
| credit_g | +0.00156 | [-0.00282, +0.00593] | 0.379 | 1 |
| magic_telescope | +0.00015 | [-0.00088, +0.00119] | 0.702 | 1 |
| phoneme | +0.00026 | [-0.00149, +0.00201] | 0.701 | 1 |
| kc1 | +0.00019 | [-0.00669, +0.00706] | 0.944 | 1 |
| ozone_8hr | -0.00003 | [-0.00110, +0.00103] | 0.936 | 1 |

M2L-16* lower on 6/15 (sign test, two-sided p = 0.607); Holm-significant: 0/15

### ΔMAE under distillation: M2L-32* − M1-32* (matched at 32); negative = M2L-32* lower
| dataset | mean diff | 95% CI (N&B) | p | p Holm |
|---|---|---|---|---|
| breast_cancer | -0.00032 | [-0.00537, +0.00474] | 0.87 | 1 |
| diabetes | +0.00056 | [-0.00264, +0.00377] | 0.65 | 1 |
| heart_statlog | -0.00134 | [-0.00890, +0.00622] | 0.648 | 1 |
| ilpd | -0.00073 | [-0.00381, +0.00234] | 0.544 | 1 |
| blood_transfusion | -0.00078 | [-0.00391, +0.00235] | 0.528 | 1 |
| mammography | -0.00029 | [-0.00272, +0.00215] | 0.762 | 1 |
| eeg_eye_state | +0.00039 | [-0.00116, +0.00194] | 0.519 | 1 |
| sick | -0.00061 | [-0.00773, +0.00650] | 0.822 | 1 |
| spambase | +0.00251 | [-0.00584, +0.01086] | 0.451 | 1 |
| banknote | -0.00052 | [-0.00337, +0.00233] | 0.638 | 1 |
| credit_g | +0.00099 | [-0.00213, +0.00411] | 0.427 | 1 |
| magic_telescope | +0.00049 | [-0.00173, +0.00271] | 0.572 | 1 |
| phoneme | +0.00000 | [-0.00128, +0.00129] | 0.994 | 1 |
| kc1 | +0.00032 | [-0.00262, +0.00326] | 0.781 | 1 |
| ozone_8hr | +0.00027 | [-0.00136, +0.00190] | 0.669 | 1 |

M2L-32* lower on 7/15 (sign test, two-sided p = 1); Holm-significant: 0/15

### ΔMAE under distillation: M1-32* − M1-16* (M1 capacity effect); negative = M1-32* lower
| dataset | mean diff | 95% CI (N&B) | p | p Holm |
|---|---|---|---|---|
| breast_cancer | +0.00070 | [-0.00308, +0.00447] | 0.636 | 1 |
| diabetes | +0.00022 | [-0.00103, +0.00147] | 0.65 | 1 |
| heart_statlog | -0.00068 | [-0.00243, +0.00108] | 0.344 | 1 |
| ilpd | +0.00023 | [-0.00155, +0.00201] | 0.735 | 1 |
| blood_transfusion | +0.00062 | [-0.00026, +0.00149] | 0.122 | 1 |
| mammography | -0.00013 | [-0.00142, +0.00116] | 0.793 | 1 |
| eeg_eye_state | -0.00036 | [-0.00179, +0.00106] | 0.52 | 1 |
| sick | +0.00108 | [-0.00260, +0.00476] | 0.462 | 1 |
| spambase | +0.00027 | [-0.00240, +0.00295] | 0.791 | 1 |
| banknote | +0.00039 | [-0.00073, +0.00151] | 0.388 | 1 |
| credit_g | -0.00022 | [-0.00116, +0.00071] | 0.548 | 1 |
| magic_telescope | -0.00011 | [-0.00180, +0.00157] | 0.861 | 1 |
| phoneme | -0.00001 | [-0.00056, +0.00053] | 0.955 | 1 |
| kc1 | -0.00056 | [-0.00358, +0.00246] | 0.635 | 1 |
| ozone_8hr | +0.00007 | [-0.00124, +0.00138] | 0.887 | 1 |

M1-32* lower on 7/15 (sign test, two-sided p = 1); Holm-significant: 0/15

### ΔMAE under distillation: M2L-32* − M2L-16* (M2L capacity effect); negative = M2L-32* lower
| dataset | mean diff | 95% CI (N&B) | p | p Holm |
|---|---|---|---|---|
| breast_cancer | -0.00046 | [-0.00393, +0.00301] | 0.73 | 1 |
| diabetes | +0.00036 | [-0.00235, +0.00307] | 0.731 | 1 |
| heart_statlog | -0.00010 | [-0.00263, +0.00243] | 0.916 | 1 |
| ilpd | -0.00058 | [-0.00268, +0.00152] | 0.488 | 1 |
| blood_transfusion | +0.00037 | [-0.00152, +0.00226] | 0.613 | 1 |
| mammography | +0.00043 | [-0.00144, +0.00231] | 0.557 | 1 |
| eeg_eye_state | +0.00004 | [-0.00169, +0.00177] | 0.95 | 1 |
| sick | +0.00054 | [-0.00260, +0.00368] | 0.658 | 1 |
| spambase | -0.00011 | [-0.00451, +0.00429] | 0.948 | 1 |
| banknote | -0.00049 | [-0.00345, +0.00248] | 0.671 | 1 |
| credit_g | -0.00079 | [-0.00344, +0.00187] | 0.457 | 1 |
| magic_telescope | +0.00023 | [-0.00066, +0.00111] | 0.517 | 1 |
| phoneme | -0.00027 | [-0.00122, +0.00068] | 0.476 | 1 |
| kc1 | -0.00043 | [-0.00499, +0.00414] | 0.807 | 1 |
| ozone_8hr | +0.00037 | [-0.00134, +0.00208] | 0.576 | 1 |

M2L-32* lower on 8/15 (sign test, two-sided p = 1); Holm-significant: 0/15

### ΔMAE under distillation: M2L-32* − M1-16* (original Phase 3d comparison (reference)); negative = M2L-32* lower
| dataset | mean diff | 95% CI (N&B) | p | p Holm |
|---|---|---|---|---|
| breast_cancer | +0.00038 | [-0.00238, +0.00314] | 0.723 | 1 |
| diabetes | +0.00078 | [-0.00342, +0.00499] | 0.632 | 1 |
| heart_statlog | -0.00202 | [-0.00929, +0.00525] | 0.484 | 1 |
| ilpd | -0.00050 | [-0.00412, +0.00312] | 0.721 | 1 |
| blood_transfusion | -0.00016 | [-0.00294, +0.00262] | 0.88 | 1 |
| mammography | -0.00042 | [-0.00324, +0.00241] | 0.704 | 1 |
| eeg_eye_state | +0.00003 | [-0.00121, +0.00128] | 0.946 | 1 |
| sick | +0.00047 | [-0.00539, +0.00632] | 0.836 | 1 |
| spambase | +0.00278 | [-0.00724, +0.01281] | 0.484 | 1 |
| banknote | -0.00013 | [-0.00264, +0.00238] | 0.892 | 1 |
| credit_g | +0.00077 | [-0.00198, +0.00353] | 0.481 | 1 |
| magic_telescope | +0.00038 | [-0.00093, +0.00169] | 0.466 | 1 |
| phoneme | -0.00001 | [-0.00166, +0.00164] | 0.99 | 1 |
| kc1 | -0.00024 | [-0.00467, +0.00419] | 0.886 | 1 |
| ozone_8hr | +0.00034 | [-0.00128, +0.00197] | 0.591 | 1 |

M2L-32* lower on 7/15 (sign test, two-sided p = 1); Holm-significant: 0/15

## Summary (post-hoc)
- MAE on original forests, M2L-16* − M1-16*: M2L-16* lower on 14/15 (sign test, two-sided p = 0.000977); Holm-significant: 0/15
- MAE on original forests, M2L-32* − M1-32*: M2L-32* lower on 15/15 (sign test, two-sided p = 6.1e-05); Holm-significant: 0/15
- MAE on original forests, M1-32* − M1-16*: M1-32* lower on 11/15 (sign test, two-sided p = 0.118); Holm-significant: 0/15
- MAE on original forests, M2L-32* − M2L-16*: M2L-32* lower on 12/15 (sign test, two-sided p = 0.0352); Holm-significant: 0/15
- MAE on original forests, M2L-32* − M1-16*: M2L-32* lower on 15/15 (sign test, two-sided p = 6.1e-05); Holm-significant: 0/15
- ΔMAE under distillation, M2L-16* − M1-16*: M2L-16* lower on 6/15 (sign test, two-sided p = 0.607); Holm-significant: 0/15
- ΔMAE under distillation, M2L-32* − M1-32*: M2L-32* lower on 7/15 (sign test, two-sided p = 1); Holm-significant: 0/15
- ΔMAE under distillation, M1-32* − M1-16*: M1-32* lower on 7/15 (sign test, two-sided p = 1); Holm-significant: 0/15
- ΔMAE under distillation, M2L-32* − M2L-16*: M2L-32* lower on 8/15 (sign test, two-sided p = 1); Holm-significant: 0/15
- ΔMAE under distillation, M2L-32* − M1-16*: M2L-32* lower on 7/15 (sign test, two-sided p = 1); Holm-significant: 0/15
