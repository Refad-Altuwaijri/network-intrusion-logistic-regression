# Network Intrusion Detection with Binary Logistic Regression

**STAT 335 – Generalized Linear Models · King Saud University**
Department of Statistics & Operations Research

Which characteristics of a network connection are associated with the odds that it is an **attack** rather than **normal traffic**? This project answers that question with a binomial GLM (logit link) in R, using a 10,000-connection sample of the KDD Cup 1999 data.

📄 **Full report:** [`STAT335_Project_Report.pdf`](STAT335_Project_Report.pdf)

---

## Key findings

| Predictor | Odds ratio | 95% CI | Reading |
|---|---|---|---|
| `serror_rate` (0 → 1) | 11.30 | 9.73 – 13.11 | Strongest warning sign: many failed SYN handshakes |
| `logged_in` = Yes | 0.186 | 0.167 – 0.207 | About 81% lower odds of an attack |
| `protocol` = ICMP (vs TCP) | 2.13 | 1.87 – 2.42 | ICMP traffic is attacked far more often |
| `protocol` = UDP (vs TCP) | 0.93 | 0.83 – 1.04 | No difference from TCP |
| `log(1 + src_bytes)` | 1.17 per unit | 1.14 – 1.20 | More bytes sent → higher odds |
| `log(1 + dst_bytes)` | 0.88 per unit | 0.86 – 0.90 | More bytes received → lower odds |
| `duration`, `count` | ≈ 1.00 | n.s. (p = 0.548, 0.101) | No detectable effect after adjustment |

All odds ratios hold the other variables fixed. For the byte variables, the effect is per one-unit increase in log(1 + bytes); equivalently, the odds change by a factor of 1.44 (`src_bytes`) or 0.74 (`dst_bytes`) each time the quantity (1 + bytes) is multiplied by 10.

**Model comparison**

| Model | Predictors | Residual deviance | AIC | Deviance reduction vs null |
|---|---|---|---|---|
| Null | intercept only | 12,908.9 | 12,910.9 | – |
| Model 1 (proposal) | duration, src_bytes, dst_bytes, count | 12,658.9 | 12,668.9 | 1.9% |
| Model 2 (primary) | Model 1 + serror_rate, logged_in, protocol | 10,364.8 | 10,382.8 | 19.7% |

Adding the three extra variables improves the fit by 17.8 percentage points of null deviance (LRT χ² = 2,294.1, df = 4, p < 0.001).

![Odds ratios](figs/forest_or.png)

---

## Method in brief

- **Model:** Y ~ Bernoulli(π), logit(π) = β₀ + β₁·duration + β₂·log(1+src_bytes) + β₃·log(1+dst_bytes) + β₄·count + β₅·serror_rate + β₆·logged_in + β₇·icmp + β₈·udp
- **Estimation:** maximum likelihood (IRLS / Fisher scoring)
- **Inference:** Wald tests and 95% Wald intervals for coefficients; likelihood-ratio (deviance) tests for nested models and single-term deletions
- **Assessment:** test of all explanatory variables (C = D₀ − D₁), leverages, Pearson and standardized deviance residuals plotted against fitted values and each predictor
- **Note:** every connection has a unique covariate pattern (n_k = 1), so the deviance and Pearson statistics are not used as goodness-of-fit tests

## Data

- **Source:** [KDD Cup 1999 Data](https://archive.ics.uci.edu/dataset/130/kdd+cup+1999+data), UCI Machine Learning Repository (derived from the 1998 DARPA intrusion-detection evaluation)
- **Original data:** KDD Cup 1999 (UCI); the full `kddcup.data.gz` has about 4.9 million rows and the 10% file `kddcup.data_10_percent.gz` has 494,021
- **Sample used:** a ready-made 10,000-row sample obtained from Kaggle and saved as `kdd_cup_1999_sample_stat335.csv` (42 columns: 41 features and the label). The exact sampling procedure is not documented, and its attack share (34.7%) is much lower than in the original 10% file (about 80%), so it is not a simple random sample of that file; the results describe this particular sample.
- **Final sample:** 10,000 connections (6,532 normal, 3,468 attack); no missing values
- **Response:** `target` = 1 for any attack type, 0 for normal traffic

## Repository structure

```
├── stat335_project.R                   # full analysis: data checks, models, tests, figures
├── kdd_cup_1999_sample_stat335.csv     # the 10,000-row sample
├── figs/                               # figures produced by the script
├── STAT335_Project_Report.pdf          # written report
└── README.md
```

## How to reproduce

Requirements: R (≥ 4.0) and the `ggplot2` package.

```r
install.packages("ggplot2")
```

Keep the script and the CSV in the same folder, then run:

```r
source("stat335_project.R")
```

The script prints all tables and test results to the console and saves the figures to `figs/`.

## Limitations

- Connections within an attack burst are probably correlated, which violates the independence assumption and may understate standard errors.
- The data come from a 1999 simulation, so effects and class proportions may not carry over to modern traffic.
- All attack types are grouped into one category, which hides differences between them.
- Results describe associations, not causes.
- About 116 attacks have very low fitted probabilities, so other variables are needed to explain them.

## Tools

R · ggplot2 · `glm` (binomial, logit)

## Author

**Refad Altuwaijri** — King Saud University
Supervised by Dr. Haya Aldossary

## Acknowledgements

Dataset: KDD Cup 1999 Data, UCI Machine Learning Repository.
Textbook: Dobson, A. J. and Barnett, A. G. (2018). *An Introduction to Generalized Linear Models*, 4th ed. CRC Press.
