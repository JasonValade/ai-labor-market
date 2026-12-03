# From the project directory: Rscript models.R
# Uses only base R. Compare its output with results/model_comparison.csv.
d <- read.csv("results/occupation_panel.csv", colClasses = c(family_code = "character"))
d <- subset(d, analysis_status == "eligible")
d$exposure_10pp <- d$exposure_beta * 10
d$job_zone <- factor(d$job_zone)
d$family_code <- factor(d$family_code)
mods <- list(
  "Unadjusted" = lm(log(median_annual_wage) ~ exposure_10pp, data = d),
  "Job Zone" = lm(log(median_annual_wage) ~ exposure_10pp + job_zone, data = d),
  "Job Zone + occupation family" =
    lm(log(median_annual_wage) ~ exposure_10pp + job_zone + family_code, data = d)
)
hc3 <- function(fit, label) {
  x <- model.matrix(fit)
  stopifnot(fit$rank == ncol(x))
  h <- hatvalues(fit)
  stopifnot(all(h < 1 - 1e-10))
  leverage_adjusted <- residuals(fit) / (1 - h)
  bread <- solve(crossprod(x))
  v <- bread %*% crossprod(x * leverage_adjusted) %*% bread
  idx <- match("exposure_10pp", colnames(x))
  b <- unname(coef(fit)[idx])
  se <- sqrt(v[idx, idx])
  ci <- b + c(-1, 1) * qt(.975, df.residual(fit)) * se
  data.frame(model = label, n = nobs(fit), log_coef = b, hc3_se = se,
             wage_pct = 100 * expm1(b), ci_low_pct = 100 * expm1(ci[1]),
             ci_high_pct = 100 * expm1(ci[2]))
}
out <- do.call(rbind, Map(hc3, mods, names(mods)))
print(out, row.names = FALSE)
write.csv(out, "results/model_comparison_R.csv", row.names = FALSE)
