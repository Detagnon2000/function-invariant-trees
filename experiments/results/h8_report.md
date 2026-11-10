# H8 (cross-format shift) and H2′ (post-hoc) — pre-registered evaluation

Datasets: 15; rows: 4125

## Export agreement (runtime vs sklearn; parse fidelity)

export                      E1_treelite       E2_onnx    E3_xgboost
test_frac_diff_max             0.027778  6.500000e-03  6.161137e-02
test_frac_diff_mean            0.000096  1.313131e-06  1.417765e-03
test_max_dp                    1.000000  1.513529e-07  1.000000e+00
probe_frac_diff_mean           0.035963  1.515152e-06  1.140273e-01
probe_frac_diff_max            0.500000  5.000000e-03  1.000000e+00
probe_max_dp                   1.000000  1.469924e-07  1.000000e+00
parse_f64                      0.000000  1.000000e+00  1.000000e+00
parse_f32                      0.000000  1.615845e-07  4.041940e-07
identical                      1.000000  1.917172e-01  2.848485e-02
frac_forests_any_test_diff     0.039798  2.020202e-04  1.779798e-01

Case assignment (pre-registered rule): {'E1_treelite': 'b', 'E2_onnx': 'b', 'E3_xgboost': 'b'}. Case (a) realised by: NONE — case (a) not realised

Reproduction check (same model/dataset/fold/seed vs scaled study): n=2250, max |ΔMAE| = 0.00e+00, mean |ΔMAE| = 0.00e+00


## H8 — export E1_treelite (case b)
| dataset | ΔMAE M1* | ΔMAE M1h* | ΔMAE M2a | ΔMAE M4* | ΔMAE M5 | baseline drift | invariant stable |
|---|---|---|---|---|---|---|---|
| breast_cancer | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| diabetes | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| heart_statlog | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| ilpd | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| blood_transfusion | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| mammography | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| eeg_eye_state | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| sick | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| spambase | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| banknote | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| credit_g | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| magic_telescope | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| phoneme | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| kc1 | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |
| ozone_8hr | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | +0.00000 (p=1) | False | True |

baseline drift on 0/15; invariant stability on 15/15 → **H8[E1_treelite] KILLED**
mean relative ΔMAE by model: {"M1*": 0.0, "M1-GB": 0.0, "M1-MLP": 0.0, "M1h*": 0.0, "M1h-GB": 0.0, "M1h-MLP": 0.0, "M2a": 0.0, "M4*": 0.0, "M4-GB": 0.0, "M4-MLP": 0.0, "M5": 0.0}

## H8 — export E2_onnx (case b)
| dataset | ΔMAE M1* | ΔMAE M1h* | ΔMAE M2a | ΔMAE M4* | ΔMAE M5 | baseline drift | invariant stable |
|---|---|---|---|---|---|---|---|
| breast_cancer | -0.00000 (p=0.8) | +0.00026 (p=0.14) | +0.00000 (p=1) | -0.00000 (p=0.81) | +0.00000 (p=0.095) | False | True |
| diabetes | +0.00000 (p=0.16) | +0.00081 (p=0.1) | +0.00000 (p=0.03) | +0.00000 (p=1) | -0.00000 (p=0.71) | False | False |
| heart_statlog | -0.00000 (p=0.94) | +0.00156 (p=0.025) | +0.00000 (p=0.19) | +0.00000 (p=0.39) | +0.00000 (p=0.18) | False | False |
| ilpd | -0.00000 (p=0.57) | +0.00129 (p=0.13) | +0.00000 (p=0.13) | +0.00000 (p=0.19) | +0.00000 (p=0.23) | False | True |
| blood_transfusion | +0.00000 (p=0.052) | +0.00058 (p=0.0067) | +0.00000 (p=0.26) | +0.00000 (p=1) | -0.00000 (p=0.85) | False | False |
| mammography | +0.00000 (p=0.21) | +0.00049 (p=0.16) | -0.00000 (p=0.81) | +0.00000 (p=1) | +0.00000 (p=0.27) | False | True |
| eeg_eye_state | +0.00000 (p=0.27) | -0.00051 (p=0.7) | +0.00000 (p=0.094) | -0.00000 (p=0.76) | +0.00000 (p=0.36) | False | True |
| sick | +0.00000 (p=0.38) | +0.00034 (p=0.28) | +0.00000 (p=0.32) | +0.00000 (p=0.19) | -0.00000 (p=0.77) | False | True |
| spambase | +0.00000 (p=0.17) | -0.00051 (p=0.69) | -0.00000 (p=0.79) | +0.00000 (p=0.19) | +0.00000 (p=0.11) | False | True |
| banknote | +0.00000 (p=0.057) | +0.00095 (p=0.22) | +0.00000 (p=1) | -0.00000 (p=0.81) | -0.00000 (p=0.79) | False | True |
| credit_g | -0.00000 (p=0.78) | -0.00023 (p=0.75) | +0.00000 (p=0.19) | -0.00000 (p=0.81) | +0.00000 (p=0.3) | False | True |
| magic_telescope | -0.00000 (p=0.57) | -0.00012 (p=0.59) | -0.00000 (p=0.91) | +0.00000 (p=0.19) | +0.00000 (p=0.31) | False | True |
| phoneme | -0.00000 (p=0.54) | +0.00071 (p=0.021) | -0.00000 (p=0.81) | +0.00000 (p=1) | -0.00000 (p=0.59) | False | False |
| kc1 | -0.00000 (p=0.84) | +0.00091 (p=0.12) | +0.00001 (p=0.28) | -0.00000 (p=0.91) | +0.00000 (p=0.0042) | True | True |
| ozone_8hr | +0.00000 (p=1) | +0.00126 (p=0.055) | +0.00000 (p=1) | -0.00000 (p=0.9) | -0.00000 (p=0.5) | False | True |

baseline drift on 1/15; invariant stability on 11/15 → **H8[E2_onnx] KILLED**
mean relative ΔMAE by model: {"M1*": 0.0, "M1-GB": 0.0, "M1-MLP": 0.0, "M1h*": 0.01869, "M1h-GB": 0.03049, "M1h-MLP": 0.00639, "M2a": 4e-05, "M4*": -0.0, "M4-GB": 0.0, "M4-MLP": -0.0, "M5": 0.0}

## H8 — export E3_xgboost (case b)
| dataset | ΔMAE M1* | ΔMAE M1h* | ΔMAE M2a | ΔMAE M4* | ΔMAE M5 | baseline drift | invariant stable |
|---|---|---|---|---|---|---|---|
| breast_cancer | -0.00000 (p=0.83) | +0.00026 (p=0.14) | +0.00000 (p=1) | -0.00000 (p=0.81) | +0.00000 (p=0.071) | False | True |
| diabetes | +0.00000 (p=0.19) | +0.00081 (p=0.1) | +0.00000 (p=0.03) | +0.00000 (p=1) | -0.00000 (p=0.95) | False | False |
| heart_statlog | -0.00000 (p=0.89) | +0.00156 (p=0.025) | +0.00000 (p=0.19) | +0.00000 (p=0.39) | +0.00000 (p=0.062) | False | False |
| ilpd | +0.00000 (p=0.18) | +0.00129 (p=0.13) | +0.00000 (p=0.13) | +0.00000 (p=0.19) | -0.00000 (p=0.6) | False | True |
| blood_transfusion | +0.00000 (p=0.077) | +0.00058 (p=0.0067) | +0.00000 (p=0.26) | +0.00000 (p=1) | +0.00000 (p=0.46) | False | False |
| mammography | +0.00000 (p=0.26) | +0.00049 (p=0.16) | -0.00000 (p=0.81) | +0.00000 (p=1) | -0.00000 (p=0.54) | False | True |
| eeg_eye_state | +0.00000 (p=0.26) | -0.00051 (p=0.7) | +0.00000 (p=0.17) | -0.00000 (p=0.76) | +0.00000 (p=0.13) | False | True |
| sick | -0.00000 (p=0.76) | +0.00034 (p=0.28) | +0.00000 (p=0.32) | +0.00000 (p=0.19) | +0.00000 (p=0.41) | False | True |
| spambase | +0.00000 (p=0.085) | -0.00051 (p=0.69) | -0.00000 (p=0.79) | +0.00000 (p=0.19) | +0.00000 (p=0.03) | True | True |
| banknote | +0.00000 (p=0.1) | +0.00095 (p=0.22) | +0.00000 (p=1) | -0.00000 (p=0.81) | -0.00000 (p=0.88) | False | True |
| credit_g | -0.00000 (p=0.78) | -0.00023 (p=0.75) | +0.00000 (p=0.19) | -0.00000 (p=0.81) | +0.00000 (p=0.19) | False | True |
| magic_telescope | -0.00000 (p=0.6) | -0.00012 (p=0.59) | -0.00000 (p=0.91) | +0.00000 (p=0.19) | -0.00000 (p=0.57) | False | True |
| phoneme | -0.00000 (p=0.87) | +0.00071 (p=0.021) | -0.00000 (p=0.81) | +0.00000 (p=1) | +0.00000 (p=0.26) | False | False |
| kc1 | -0.00000 (p=0.52) | +0.00091 (p=0.12) | +0.00001 (p=0.28) | -0.00000 (p=0.91) | +0.00000 (p=0.0086) | True | True |
| ozone_8hr | +0.00000 (p=1) | +0.00126 (p=0.055) | +0.00000 (p=1) | -0.00000 (p=0.9) | +0.00000 (p=0.018) | True | True |

baseline drift on 3/15; invariant stability on 11/15 → **H8[E3_xgboost] KILLED**
mean relative ΔMAE by model: {"M1*": 0.0, "M1-GB": 0.0, "M1-MLP": 0.0, "M1h*": 0.01869, "M1h-GB": 0.03049, "M1h-MLP": 0.00639, "M2a": 4e-05, "M4*": -0.0, "M4-GB": 0.0, "M4-MLP": -0.0, "M5": 0.0}

**Case (a)**: not realised

**Case (b)**: E1_treelite: KILLED; E2_onnx: KILLED; E3_xgboost: KILLED

## H2′ (POST-HOC; original H2 verdict KILLED stands): M1h* vs M4*, M5
| dataset | M1h*−M4* | 95% CI | M4* within EB or better | M1h*−M5 CI hi<0 |
|---|---|---|---|---|
| breast_cancer | +0.0000 | [-0.0105, +0.0105] | True | False |
| diabetes | -0.0052 | [-0.0103, -0.0001] | False | True |
| heart_statlog | -0.0023 | [-0.0074, +0.0029] | True | False |
| ilpd | -0.0127 | [-0.0262, +0.0008] | True | True |
| blood_transfusion | -0.0030 | [-0.0095, +0.0035] | True | False |
| mammography | -0.0089 | [-0.0128, -0.0050] | False | True |
| eeg_eye_state | +0.0006 | [-0.0044, +0.0056] | True | False |
| sick | -0.0079 | [-0.0112, -0.0047] | False | False |
| spambase | +0.0109 | [+0.0042, +0.0176] | True | False |
| banknote | -0.0095 | [-0.0221, +0.0031] | True | False |
| credit_g | -0.0049 | [-0.0087, -0.0010] | False | True |
| magic_telescope | -0.0068 | [-0.0129, -0.0007] | False | True |
| phoneme | -0.0154 | [-0.0184, -0.0123] | False | True |
| kc1 | -0.0009 | [-0.0066, +0.0049] | True | False |
| ozone_8hr | -0.0093 | [-0.0162, -0.0023] | False | True |

M4* within EB or better on 8/15; M1h* beats both on 6/15 → **H2′ (post-hoc) NOT SUPPORTED**
Descriptive: M1h* significantly better than M1* on 4/15, worse on 0/15
