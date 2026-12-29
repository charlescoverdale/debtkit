# How often does the t test in dk_bohn_test() find a response that is not there?
# ?dk_bohn_test quotes the results. Run from the package root, with debtkit installed
# (half a minute or so):
#   Rscript paper/bohn_size.R
#
# Each government has a primary balance that wanders around zero: a first-order
# autoregression with persistence `phi` and a standard deviation of 2 per cent of
# GDP, and ignores its debt. Debt then follows from the balance by the debt equation in
# dk_project(), with an interest-growth gap that averages `gap` and has a standard
# deviation of 2 points. The first 30 years are thrown away.
#
# Writes paper/data/bohn_size.csv.

library(debtkit)
samples <- 20000

simulate <- function(n, phi, gap, samples) {
  years <- 30 + n
  noise <- matrix(0, samples, years)
  for (t in 2:years) {
    noise[, t] <- phi * noise[, t - 1] + rnorm(samples, 0, 0.02 * sqrt(1 - phi^2))
  }
  balance <- debt <- matrix(0, samples, years)
  debt[, 1] <- 0.6
  for (t in 2:years) {
    balance[, t] <- noise[, t]
    debt[, t] <- (1 + gap + rnorm(samples, 0, 0.02)) * debt[, t - 1] - balance[, t]
  }
  used <- (years - n + 1):years
  list(balance = balance[, used], debt = debt[, used - 1])
}

# The t-statistic of the slope in each row, with ordinary and Newey-West errors, as
# in dk_bohn_test() but for all samples at once
t_statistics <- function(y, x) {
  n <- ncol(y)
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
  list(ordinary = slope / sqrt(rowSums(e^2) / (n - 2) / sxx),
       robust = slope * sxx / sqrt(s))
}

designs <- expand.grid(n = c(20, 30, 50, 80), phi = c(0, 0.5, 0.8), gap = c(-0.04, -0.01, 0.02))
set.seed(20261229)
out <- do.call(rbind, lapply(seq_len(nrow(designs)), function(i) {
  d <- designs[i, ]
  s <- simulate(d$n, d$phi, d$gap, samples)
  t <- t_statistics(s$balance, s$debt)
  # The package gives the same numbers for the first few samples
  for (k in 1:3) for (robust in c(FALSE, TRUE)) {
    b <- dk_bohn_test(s$balance[k, ], s$debt[k, ], robust_se = robust)
    stopifnot(all.equal(b$rho / b$rho_se, t[[1 + robust]][k]))
  }
  # A positive response with a two-sided p-value below 5 per cent
  found <- function(t) round(100 * mean(t > qt(0.975, d$n - 2)), 1)
  cbind(d, ordinary = found(t$ordinary), robust = found(t$robust))
}))
write.csv(out, "paper/data/bohn_size.csv", row.names = FALSE)
print(out, row.names = FALSE)

# The sentences in ?dk_bohn_test
below <- out[out$gap == -0.01, ]
short <- out[out$n <= 30, ]
worst <- out[which.max(out$ordinary), ]
said <- c(low = 9, high = 18, worst = 30)
here <- c(range(below$ordinary), worst$ordinary)
print(rbind(said, here))
stopifnot(abs(here - said) < 0.6, worst$phi == 0.8, worst$gap == 0.02,
          # Robust errors "often" make it worse with 20 or 30 years, and cure nothing
          mean(short$robust > short$ordinary) > 0.5, max(out$robust) > 20)
