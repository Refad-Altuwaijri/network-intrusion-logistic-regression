# =====================================================================
# STAT 335 - GLM Project
# Analysis of Network Intrusions Using Binary Logistic Regression
# Data: KDD Cup 1999 (UCI ML Repository, dataset 130) - 10,000-row sample
#       (kdd_cup_1999_sample_stat335.csv, obtained from Kaggle)
# Run: place this script and the CSV in the same folder, then source() it.
# Requires: R (>= 4.0) and the ggplot2 package.
# =====================================================================
library(ggplot2)
dir.create("figs", showWarnings = FALSE)
purple <- "#3A3BAB"; orange <- "#C96A08"

# ---------------------------------------------------------------- 1. DATA
d_raw <- read.csv("kdd_cup_1999_sample_stat335.csv")
cat("Rows in file:", nrow(d_raw), " Columns:", ncol(d_raw), " Missing values:", sum(is.na(d_raw)), "\n")
# ---- Duplicate check BEFORE fixing the final sample size
n_dup_all <- sum(duplicated(d_raw))                       # identical on all 42 columns
vars_model <- c("duration", "src_bytes", "dst_bytes", "count", "serror_rate", "logged_in", "protocol_type")
n_dup_mod <- sum(duplicated(d_raw[, vars_model]))         # identical on the 8 variables used in the model
cat("Duplicate rows (all 42 columns):", n_dup_all, "\n")
cat("Duplicate rows (7 predictors):", n_dup_mod, "\n")
d <- d_raw[!duplicated(d_raw), ]                          # keep first copy of each record
cat("FINAL ANALYSIS SAMPLE SIZE n =", nrow(d), "\n")
d$attack   <- factor(d$target, levels = c(0, 1), labels = c("Normal", "Attack"))
d$protocol <- relevel(factor(d$protocol_type), ref = "tcp")
d$logged_in <- factor(d$logged_in, levels = c(0, 1), labels = c("No", "Yes"))
d$log_src  <- log1p(d$src_bytes)     # log(1 + x): bytes are right-skewed with zeros
d$log_dst  <- log1p(d$dst_bytes)
print(table(d$attack)); print(round(prop.table(table(d$attack)), 4))
cat("Share of zeros: duration", mean(d$duration == 0), " src_bytes", mean(d$src_bytes == 0),
    " dst_bytes", mean(d$dst_bytes == 0), "\n")

# ---------------------------------------------------------------- 2. EDA
print(aggregate(cbind(duration, src_bytes, dst_bytes, count, serror_rate) ~ attack, d,
                function(x) c(mean = mean(x), median = median(x))))
print(round(prop.table(table(d$protocol, d$attack), 1), 3))
print(round(prop.table(table(d$logged_in, d$attack), 1), 3))

th <- theme_minimal(base_size = 13) + theme(legend.position = "none")
cols <- c(Normal = purple, Attack = orange)
p1 <- ggplot(d, aes(attack, log_src, fill = attack)) + geom_boxplot(alpha = .8) +
  scale_fill_manual(values = cols) + labs(x = NULL, y = "log(1 + src_bytes)") + th
ggsave("figs/eda_src_bytes.png", p1, width = 4.2, height = 3.6, dpi = 200)
p2 <- ggplot(d, aes(attack, log_dst, fill = attack)) + geom_boxplot(alpha = .8) +
  scale_fill_manual(values = cols) + labs(x = NULL, y = "log(1 + dst_bytes)") + th
ggsave("figs/eda_dst_bytes.png", p2, width = 4.2, height = 3.6, dpi = 200)
p3 <- ggplot(d, aes(serror_rate, fill = attack)) + geom_histogram(bins = 25, position = "identity", alpha = .6) +
  scale_fill_manual(values = cols) + labs(x = "serror_rate", y = "Connections", fill = NULL) +
  theme_minimal(base_size = 13) + theme(legend.position = "top")
ggsave("figs/eda_serror.png", p3, width = 5.2, height = 3.6, dpi = 200)
pr <- as.data.frame(prop.table(table(d$protocol, d$attack), 1)); names(pr) <- c("protocol", "attack", "p")
p4 <- ggplot(subset(pr, attack == "Attack"), aes(protocol, p)) + geom_col(fill = purple, width = .6) +
  geom_text(aes(label = sprintf("%.1f%%", 100 * p)), vjust = -.4) + ylim(0, .6) +
  labs(x = "Protocol", y = "Proportion of attacks") + th
ggsave("figs/eda_protocol.png", p4, width = 4.2, height = 3.6, dpi = 200)
li <- as.data.frame(prop.table(table(d$logged_in, d$attack), 1)); names(li) <- c("logged_in", "attack", "p")
p5 <- ggplot(subset(li, attack == "Attack"), aes(logged_in, p)) + geom_col(fill = purple, width = .5) +
  geom_text(aes(label = sprintf("%.1f%%", 100 * p)), vjust = -.4) + ylim(0, .6) +
  labs(x = "logged_in", y = "Proportion of attacks") + th
ggsave("figs/eda_loggedin.png", p5, width = 3.6, height = 3.6, dpi = 200)

# ---------------------------------------------------------------- 3. MODELS
m0 <- glm(attack ~ 1, binomial(link = "logit"), d)
m1 <- glm(attack ~ duration + log_src + log_dst + count, binomial(link = "logit"), d)   # approved proposal
m2 <- glm(attack ~ duration + log_src + log_dst + count + serror_rate + logged_in + protocol,
          binomial(link = "logit"), d)                                                     # primary model
cat("\n===== Model 1 (proposal predictors) =====\n"); print(summary(m1))
cat("\n===== Model 2 (primary model) =====\n");        print(summary(m2))

# ---------------------------------------------------------------- 4. INFERENCE
or <- exp(cbind(OR = coef(m2), confint.default(m2)))       # Wald CIs
cat("\nOdds ratios with Wald 95% CI (Model 2); Wald statistic = z^2\n"); print(round(or, 3))
cat("\nLikelihood-ratio tests\n")
print(anova(m0, m1, test = "Chisq")); print(anova(m1, m2, test = "Chisq"))
print(drop1(m2, test = "Chisq"))
cat("\nAIC: null", AIC(m0), " M1", AIC(m1), " M2", AIC(m2), "\n")
cat("Deviance: null", deviance(m0), " M1", deviance(m1), " M2", deviance(m2), "\n")
cat("Proportional reduction in deviance vs null: M1", 1 - deviance(m1)/deviance(m0), " M2", 1 - deviance(m2)/deviance(m0), "\n")
wald <- summary(m2)$coefficients
# forest plot of odds ratios
fo <- data.frame(term = rownames(or)[-1], or[-1, ]); names(fo)[2:4] <- c("OR", "lo", "hi")
fo$term <- factor(fo$term, levels = rev(fo$term))
pf <- ggplot(fo, aes(OR, term)) + geom_vline(xintercept = 1, linetype = 2, colour = "grey50") +
  geom_pointrange(aes(xmin = lo, xmax = hi), colour = purple) + scale_x_log10() +
  labs(x = "Odds ratio (log scale), 95% Wald CI", y = NULL) + theme_minimal(base_size = 12)
ggsave("figs/forest_or.png", pf, width = 6.2, height = 3.8, dpi = 200)

# ---------------------------------------------------------------- 5. ASSESSMENT (Chapter 7, Sections 7.5-7.6)
# (a) Test of all explanatory variables: C = D0 - D1 ~ chi-square(p), minimal model = intercept only
for (mm in list(m1, m2)) cat("C = D0 - D1 =", deviance(m0) - deviance(mm), " df =", length(coef(mm)) - 1,
    " p =", pchisq(deviance(m0) - deviance(mm), length(coef(mm)) - 1, lower.tail = FALSE), "\n")
# (b) Residuals for logistic regression (Section 7.6); every connection is its own covariate pattern (n_k = 1)
y01 <- as.numeric(d$attack == "Attack")
d$p2 <- fitted(m2)
h   <- hatvalues(m2)                                         # leverage h_kk
eP  <- (y01 - d$p2) / sqrt(d$p2 * (1 - d$p2))                 # Pearson residual
eD  <- residuals(m2, type = "deviance")                       # deviance residual
d$rP <- eP / sqrt(1 - h)                                      # standardized Pearson residual
d$rD <- eD / sqrt(1 - h)                                      # standardized deviance residual
cat("\nSum eP^2 (= Pearson X2):", sum(eP^2), "   Sum eD^2 (= D):", sum(eD^2), "  n - p:", nrow(d) - length(coef(m2)), "\n")
cat("Max leverage:", max(h), "  mean leverage:", mean(h), " (p/n =", length(coef(m2)) / nrow(d), ")\n")
cat("Standardized deviance residuals: min", min(d$rD), " max", max(d$rD), "\n")
cat("|rD| > 2:", sum(abs(d$rD) > 2), "  |rD| > 3:", sum(abs(d$rD) > 3), "\n")
cat("|eP| > 3:", sum(abs(eP) > 3), " of which attacks:", sum(abs(eP) > 3 & y01 == 1), " with fitted < 0.10:", sum(abs(eP) > 3 & d$p2 < .1), "\n")
cat("Covariate patterns m =", nrow(unique(d[, c("duration","src_bytes","dst_bytes","count","serror_rate","logged_in","protocol")])), " of n =", nrow(d), "\n")
# mean standardized deviance residual by quintile of each continuous predictor (looking for trend)
for (v in c("duration", "log_src", "log_dst", "count", "serror_rate", "p2")) {
  q <- cut(d[[v]], unique(quantile(d[[v]], seq(0, 1, .2))), include.lowest = TRUE)
  cat("Mean rD by quintile of", v, ":", round(tapply(d$rD, q, mean), 2), "\n") }
pa <- ggplot(d, aes(p2, rD, colour = attack)) + geom_point(alpha = .35, size = .8) +
  scale_colour_manual(values = cols) + geom_hline(yintercept = 0, linetype = 2) +
  labs(x = "Fitted probability of attack", y = "Standardized deviance residual", colour = NULL) +
  theme_minimal(base_size = 12) + theme(legend.position = "top")
ggsave("figs/resid_fitted.png", pa, width = 5.2, height = 3.6, dpi = 200)
long <- do.call(rbind, lapply(c("duration", "log_src", "log_dst", "count", "serror_rate"),
  function(v) data.frame(variable = v, x = d[[v]], rD = d$rD, attack = d$attack)))
long$variable <- factor(long$variable, levels = c("duration", "log_src", "log_dst", "count", "serror_rate"))
pb <- ggplot(long, aes(x, rD, colour = attack)) + geom_point(alpha = .25, size = .5) +
  scale_colour_manual(values = cols) + geom_hline(yintercept = 0, linetype = 2) +
  facet_wrap(~variable, scales = "free_x", nrow = 2) +
  labs(x = NULL, y = "Standardized deviance residual", colour = NULL) +
  theme_minimal(base_size = 11) + theme(legend.position = "top")
ggsave("figs/resid_predictors.png", pb, width = 6.4, height = 4.4, dpi = 200)
pq <- ggplot(d, aes(sample = rD)) + stat_qq(colour = purple, size = .6) + stat_qq_line(linetype = 2) +
  labs(x = "Theoretical Normal quantiles", y = "Standardized deviance residual") + theme_minimal(base_size = 12)
ggsave("figs/resid_qq.png", pq, width = 4.4, height = 3.6, dpi = 200)
# Wald statistics and LRT for the group of protocol dummies
cat("\nLRT for protocol (2 df):\n"); print(drop1(m2, ~ protocol, test = "Chisq"))
# interpretation helpers: odds ratio per practical unit
cat("\nOdds ratios per practical unit:\n")
cat("serror_rate +0.1:", exp(0.1 * coef(m2)["serror_rate"]), "\n")
cat("count +10:", exp(10 * coef(m2)["count"]), "\n")
cat("duration +10s:", exp(10 * coef(m2)["duration"]), "\n")
cat("src_bytes x10:", exp(log(10) * coef(m2)["log_src"]), " ; dst_bytes x10:", exp(log(10) * coef(m2)["log_dst"]), "\n")
sessionInfo()
