# How often does dk_bohn_test() find a response that is not there, and how often does
# it miss one that is? ?dk_bohn_test quotes the results. Run from the package root,
# with debtkit installed (half a minute or so):
#   Rscript paper/bohn_size.R
#
# Each government has a primary balance that wanders around zero: a first-order
# autoregression with persistence `phi` and a standard deviation of 2 per cent of
# GDP. It adds `rho` for each 1 of debt above 60 per cent of GDP; with rho = 0 it
# ignores its debt. Debt then follows from the balance by the debt equation in
# dk_project(), with an interest-growth gap that averages `gap` and has a standard
# deviation of 2 points. The first 30 years are thrown away.
#
# Writes paper/data/bohn_size.csv.

library(debtkit)
samples <- 20000

simulate <- function(n, phi, gap, rho, samples) {
  years <- 30 + n
  noise <- matrix(0, samples, years)
  for (t in 2:years) {
    noise[, t] <- phi * noise[, t - 1] + rnorm(samples, 0, 0.02 * sqrt(1 - phi^2))
  }
  balance <- debt <- matrix(0, samples, years)
  debt[, 1] <- 0.6
  for (t in 2:years) {
    balance[, t] <- noise[, t] + rho * (debt[, t - 1] - 0.6)
    debt[, t] <- (1 + gap + rnorm(samples, 0, 0.02)) * debt[, t - 1] - balance[, t]
  }
  used <- (years - n + 1):years
  list(balance = balance[, used], debt = debt[, used - 1])
}

# The t-statistic of the slope in each row, with ordinary and Newey-West errors, as
# in dk_bohn_test() but for all samples at once. With `quadratic` it is that of the
# response at the latest debt: in a regression on x and x^2, with x the distance from
# the latest debt, the slope of x is the response where x is zero. Taking x^2 out of x
# and y first leaves a regression on x alone (Frisch, Waugh and Lovell).
t_statistics <- function(y, x, quadratic = FALSE) {
  n <- ncol(y)
  if (quadratic) {
    x <- x - x[, n]
    square <- x^2 - rowMeans(x^2)
    without <- function(v) v - rowMeans(v) - square * rowSums(v * square) / rowSums(square^2)
    x <- without(x)
    y <- without(y)
  }
  x <- x - rowMeans(x)
  y <- y - rowMeans(y)
  sxx <- rowSums(x^2)
  slope <- rowSums(x * y) / sxx
  e <- y - slope * x
  score <- x * e
  s <- rowSums(score^2)
  lags <- floor(4 * (n / 100)^(2 / 9))
  for (j in seq_len(lags)) {
    s <- s + 2 * (1 - j / (lags + 1)) *
      rowSums(score[, (j + 1):n, drop = FALSE] * score[, 1:(n - j), drop = FALSE])
  }
  list(ordinary = slope / sqrt(rowSums(e^2) / (n - 2 - quadratic) / sxx),
       robust = slope * sxx / sqrt(s))
}

designs <- rbind(
  expand.grid(n = c(20, 30, 50, 80), phi = c(0, 0.5, 0.8), gap = c(-0.04, -0.01, 0.02), rho = 0),
  expand.grid(n = c(30, 50, 80, 120), phi = 0.5, gap = -0.01, rho = c(0.05, 0.1, 0.2))
)
set.seed(20261229)
out <- do.call(rbind, lapply(seq_len(nrow(designs)), function(i) {
  d <- designs[i, ]
  s <- simulate(d$n, d$phi, d$gap, d$rho, samples)
  t <- t_statistics(s$balance, s$debt)
  t2 <- t_statistics(s$balance, s$debt, quadratic = TRUE)
  # The package gives the same numbers for the first few samples
  for (k in 1:3) for (robust in c(FALSE, TRUE)) {
    b <- dk_bohn_test(s$balance[k, ], s$debt[k, ], robust_se = robust)
    mine <- t[[1 + robust]][k]
    stopifnot(all.equal(b$rho / b$rho_se, mine),
              b$sustainable == (mine > b$t_critical))
    b2 <- dk_bohn_test(s$balance[k, ], s$debt[k, ], method = "quadratic", robust_se = robust)
    mine <- t2[[1 + robust]][k]
    stopifnot(all.equal(b2$response / b2$response_se, mine),
              b2$sustainable == (mine > b2$t_critical))
  }
  usual <- qt(0.975, d$n - 2)
  found <- function(t, limit) round(100 * mean(t > limit), 1)
  cbind(d, usual_ordinary = found(t$ordinary, usual), usual_robust = found(t$robust, usual),
        rule_ordinary = found(t$ordinary, b$t_critical), rule_robust = found(t$robust, b$t_critical),
        quadratic_ordinary = found(t2$ordinary, b$t_critical),
        quadratic_robust = found(t2$robust, b$t_critical))
}))
write.csv(out, "paper/data/bohn_size.csv", row.names = FALSE)
print(out, row.names = FALSE)

# The sentences in ?dk_bohn_test
none <- out[out$rho == 0, ]
below <- none[none$gap == -0.01, ]
long <- none[none$n >= 50, ]
one <- out[out$rho == 0.1 & out$n == 50, ]
slow <- below[below$phi == 0.8 & below$n == 50, ]
said <- c(usual_low = 9, usual_high = 18, rule_low = 2, rule_high = 9, worst = 20,
          worst_robust = 11, response = 3, slow_line = 6, slow_quadratic = 13)
here <- c(range(below$usual_ordinary), range(below$rule_ordinary), max(none$rule_ordinary),
          max(long$rule_robust), one$rule_ordinary, slow$rule_ordinary, slow$quadratic_ordinary)
print(rbind(said, here))
stopifnot(abs(here - said) < 0.6,
          # "Two or three times as many" with a curve, at worst
          round(with(none[none$rule_ordinary > 2, ], max(quadratic_ordinary / rule_ordinary))) == 3,
          # The worst case is the most persistent balance with interest above growth
          none$phi[which.max(none$rule_ordinary)] == 0.8, none$gap[which.max(none$rule_ordinary)] == 0.02,
          # Robust errors are worse than ordinary ones in most short samples
          mean(with(none[none$n <= 30, ], rule_robust > rule_ordinary)) > 0.5)
