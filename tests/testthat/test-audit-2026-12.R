# Each test pins a fault found in the December 2026 audit.

# Draw to a null device and keep what a graphics function was called with
capture_calls <- function(expr, fun) {
  calls <- list()
  local_mocked_bindings(
    !!fun := function(...) {
      calls[[length(calls) + 1]] <<- list(...)
      getExportedValue("graphics", fun)(...)
    },
    .package = "debtkit"
  )
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  force(expr)
  calls
}

test_that("dk_gfn() interest matches money amounts when GDP grows", {
  r <- c(.05, .04, .03, .05, .06)
  g <- c(.05, -.02, .03, .04, .01)
  pb <- c(0, -.02, .01, .02, -.03)
  gdp <- 100
  debt <- 90
  right <- numeric(5)
  for (t in 1:5) {
    gdp <- gdp * (1 + g[t])
    interest <- r[t] * debt
    right[t] <- interest / gdp
    debt <- debt + interest - pb[t] * gdp
  }
  res <- dk_gfn(.9, r, 7, pb, gdp_growth = g)
  expect_equal(res$interest_payments, right)
  expect_equal(res$gfn, right - pb + .9 / 7)

  # With r = g and a balanced budget the ratio is flat: .05 / 1.05 * .9
  flat <- dk_gfn(.9, .05, 7, 0, gdp_growth = .05)
  expect_equal(flat$interest_payments, rep(.05 / 1.05 * .9, 5))
})

test_that("dk_gfn() interest is the interest effect in dk_project()", {
  g <- c(.01, .02, .03, .04, .05)
  res <- dk_gfn(1.2, .04, 8, -.01, gdp_growth = g)
  proj <- dk_project(1.2, .04, g, -.01, horizon = 5)
  expect_equal(res$interest_payments, proj$decomposition$interest_effect)
})

test_that("dk_gfn() says when it assumes no growth, and keeps the old path", {
  expect_message(res <- dk_gfn(.9, .05, 7, 0, 5), "GDP is assumed not to grow")
  expect_equal(res$interest_payments, .05 * .9 * 1.05^(0:4))
  expect_no_message(dk_gfn(.9, .05, 7, 0, gdp_growth = .03))
  expect_error(dk_gfn(.9, .05, 7, 0, gdp_growth = -1), "greater than -1")
  expect_error(dk_gfn(.9, .05, 7, 0, gdp_growth = c(.01, .02)), "length 1 or 5")
})

test_that("a one-year maturity profile is not read as an average maturity", {
  expect_message(
    one <- dk_gfn(.9, .03, .15, 0, horizon = 1, gdp_growth = 0),
    "share of GDP maturing"
  )
  expect_equal(one$maturing_debt, .15)
  # 7 cannot be a share of GDP when debt is 90%, so it is still a maturity
  expect_equal(dk_gfn(.9, .03, 7, 0, horizon = 1, gdp_growth = 0)$maturing_debt, .9 / 7)
  # Debt of 230% and "2": 200% of GDP maturing, or a two-year average maturity
  expect_error(dk_gfn(2.3, .03, 2, 0, horizon = 1, gdp_growth = 0), "average_maturity")
})

test_that("average_maturity states the meaning", {
  a <- dk_gfn(2.3, .03, primary_balance = 0, horizon = 1, gdp_growth = 0,
              average_maturity = 2)
  expect_equal(a$maturing_debt, 1.15)
  b <- dk_gfn(.9, .03, primary_balance = 0, gdp_growth = 0, average_maturity = 6)
  expect_equal(b$maturing_debt, rep(.15, 5))
  expect_error(dk_gfn(.9, .03, 7, 0, gdp_growth = 0, average_maturity = 7), "one of")
  expect_error(dk_gfn(.9, .03, primary_balance = 0, gdp_growth = 0), "one of")
})

test_that("the financing needs chart stacks a primary surplus below zero", {
  x <- dk_gfn(.9, .03, 7, .02, gdp_growth = 0)
  calls <- capture_calls(plot(x), "barplot")
  expect_length(calls, 2)
  up <- calls[[1]][[1]]
  down <- calls[[2]][[1]]
  # Year 1: surplus 2 below zero, interest 2.7 and maturing 12.86 above it
  expect_equal(up[, 1], c(0, 2.7, 90 / 7))
  expect_equal(down[, 1], c(-2, 0, 0))
  expect_lte(calls[[1]]$ylim[1], -2)
  # A deficit needs no second layer
  y <- dk_gfn(.9, .03, 7, -.02, gdp_growth = 0)
  expect_length(capture_calls(plot(y), "barplot"), 1)
})

test_that("debt-profile ratings follow IMF (2013) Tables 5a and 5b", {
  rate <- function(name, value, type) {
    dk_heat_map(.4, .05, stats::setNames(list(value), name), type)$ratings[[name]]
  }
  # Per cent of total debt: lower benchmark, upper benchmark
  imf <- list(
    list("nonresident_share", "ae", 30, 45),
    list("nonresident_share", "em", 15, 45),
    list("fx_share", "em", 20, 60),
    list("change_st_debt", "ae", 1, 1.5),
    list("change_st_debt", "em", .5, 1)
  )
  for (b in imf) {
    lo <- b[[3]] / 100
    hi <- b[[4]] / 100
    got <- vapply(c(lo * .95, lo * 1.05, hi * .95, hi * 1.05),
                  rate, character(1), name = b[[1]], type = b[[2]])
    expect_equal(got, c("low", "medium", "medium", "high"), info = paste(b[1:2]))
  }
})

test_that("foreign-currency debt is not rated for advanced economies", {
  hm <- dk_heat_map(.4, .05, list(fx_share = .9, share_st_debt = .12), "ae")
  expect_identical(hm$ratings$fx_share, NA_character_)
  expect_equal(hm$values$fx_share, .9)
  expect_equal(hm$overall, "medium")
  expect_output(suppressMessages(print(hm)), "Foreign currency share .*90%.*not rated")
})

test_that("an unnamed debt profile is an error, not ignored", {
  expect_error(dk_heat_map(.4, .05, list(.9), "em"), "named list")
})

# A debt series with persistent errors in the primary balance
bohn_data <- function(n = 40, seed = 3) {
  set.seed(seed)
  debt <- .6 + cumsum(rnorm(n, .005, .02))
  e <- as.numeric(stats::arima.sim(list(ar = .7), n, sd = .01))
  list(debt = debt, pb = -.02 + .05 * debt + e)
}

# Newey-West standard error of the second coefficient, written as a quadratic form
nw_se <- function(fit) {
  X <- model.matrix(fit)
  n <- nrow(X)
  lag <- floor(4 * (n / 100)^(2 / 9))
  W <- pmax(1 - abs(outer(1:n, 1:n, "-")) / (lag + 1), 0)
  B <- solve(crossprod(X))
  sqrt((B %*% t(X) %*% (W * tcrossprod(resid(fit))) %*% X %*% B)[2, 2])
}

test_that("the quadratic Bohn verdict is about the response at current debt", {
  set.seed(1)
  d <- seq(.8, 1.4, length.out = 40)
  y <- .30 * d - .25 * d^2 + rnorm(40, 0, .001)
  b <- dk_bohn_test(y, d, method = "quadratic")
  # Centre debt on its latest value: the linear term is then the response there
  z <- d - 1.4
  at_latest <- summary(lm(y ~ z + I(z^2)))$coefficients["z", ]
  expect_equal(b$response, at_latest[["Estimate"]])
  expect_equal(b$response_se, at_latest[["Std. Error"]])
  expect_equal(b$response_pvalue, at_latest[["Pr(>|t|)"]])
  expect_equal(b$response_debt, 1.4)
  expect_false(b$sustainable)
  # rho is still the coefficient on debt
  expect_equal(b$rho, coef(lm(y ~ d + I(d^2)))[["d"]])
  out <- paste(cli::cli_fmt(print(b)), collapse = " ")
  expect_match(out, "Bohn condition not met: response at latest debt <= 0")

  # Flat at zero debt and rising after: rho is about 0, the response is not
  y2 <- .10 * d^2 + rnorm(40, 0, .001)
  b2 <- dk_bohn_test(y2, d, method = "quadratic")
  expect_gt(b2$rho_pvalue, .05)
  expect_true(b2$sustainable)
})

test_that("rolling Bohn regressions use HAC standard errors when asked", {
  s <- bohn_data()
  roll <- dk_bohn_test(s$pb, s$debt, method = "rolling", window = 20, robust_se = TRUE)
  i <- 21:40
  f <- lm(s$pb[i] ~ s$debt[i])
  se <- nw_se(f)
  expect_equal(roll$rho_se, se)
  expect_equal(roll$rho_pvalue, 2 * pt(-abs(coef(f)[[2]] / se), 18))
  expect_equal(roll$rho_ts$rho_upper[21], coef(f)[[2]] + qt(.975, 18) * se)
  expect_true(roll$robust_se)
})

test_that("the rolling band is a t interval", {
  s <- bohn_data()
  roll <- dk_bohn_test(s$pb, s$debt, method = "rolling", window = 10)
  for (k in c(1, 31)) {
    i <- k:(k + 9)
    ci <- confint(lm(s$pb[i] ~ s$debt[i]))[2, ]
    expect_equal(unlist(roll$rho_ts[k, c("rho_lower", "rho_upper")]), ci,
                 ignore_attr = TRUE)
  }
})

test_that("the Bohn plot draws the interval that goes with the printed SE", {
  s <- bohn_data(seed = 10)
  b <- dk_bohn_test(s$pb, s$debt, robust_se = TRUE)
  drawn <- capture_calls(plot(b), "arrows")[[1]]
  expect_equal(c(drawn[[2]], drawn[[4]]), b$rho + c(-1, 1) * qt(.975, 38) * b$rho_se)
  # p is above 5% here, so the interval has to include zero
  expect_gt(b$rho_pvalue, .05)
  expect_lt(drawn[[2]] * drawn[[4]], 0)

  q <- dk_bohn_test(s$pb, s$debt, method = "quadratic")
  z <- s$debt - s$debt[40]
  ci <- confint(lm(s$pb ~ z + I(z^2)))["z", ]
  drawn <- capture_calls(plot(q), "arrows")[[1]]
  expect_equal(c(drawn[[2]], drawn[[4]]), unname(ci))
})

test_that("a missing control is left out and counted", {
  s <- bohn_data()
  k <- data.frame(z = c(NA, rnorm(39)))
  expect_equal(dk_bohn_test(s$pb, s$debt, controls = k)$n_obs, 39)
  rob <- dk_bohn_test(s$pb, s$debt, controls = k, robust_se = TRUE)
  expect_equal(rob$rho_se, nw_se(lm(s$pb ~ s$debt + k$z)))
  roll <- dk_bohn_test(s$pb, s$debt, controls = k, method = "rolling", window = 20)
  expect_equal(roll$n_obs, 39)
})

test_that("debt that does not vary gives a clear error", {
  expect_error(dk_bohn_test(rnorm(10), rep(.6, 10)), "does not vary")
})

test_that("dk_compare() puts each scenario in its own calendar years", {
  a <- dk_project(.90, .03, .04, 0, horizon = 4, date = as.Date("2024-01-01"))
  b <- dk_project(.80, .03, .04, 0, horizon = 4, date = as.Date("2026-01-01"))
  p <- dk_compare(A = a, B = b)$paths
  expect_equal(p$year, 2024:2030)
  k <- 1.03 / 1.04
  expect_equal(p$A, c(.90 * k^(0:4), NA, NA))
  expect_equal(p$B, c(NA, NA, .80 * k^(0:4)))
  # The order they are given in does not matter
  expect_equal(dk_compare(B = b, A = a)$paths[names(p)], p)

  undated <- dk_project(.80, .03, .04, 0, horizon = 6)
  expect_error(dk_compare(A = a, U = undated), "U.*has none")
  p0 <- dk_compare(U = undated, V = dk_project(.90, .03, .04, 0, horizon = 4))$paths
  expect_equal(p0$year, 0:6)
  expect_equal(p0$V, c(.90 * k^(0:4), NA, NA))
})

test_that("dk_compare() refuses names that would overwrite each other", {
  a <- dk_project(.90, .03, .04, 0, horizon = 4)
  b <- dk_project(.80, .03, .04, 0, horizon = 4)
  expect_error(dk_compare(A = a, A = b), "unique")
  expect_error(dk_compare(year = a), "unique")
})

# A dk_shocks object with known coefficients
make_shocks <- function(A, sd) {
  structure(list(vcov = diag(sd^2), means = c(0, 0, 0), method = "var",
                 var_coefficients = A, n_obs = 100, bootstrap = FALSE),
            class = "dk_shocks")
}

test_that("persistent shocks widen the fan as the algebra says", {
  # Only the primary balance is shocked and r = g, so terminal debt is debt less
  # the sum of an AR(1): sd * sqrt(sum(((1 - phi^j) / (1 - phi))^2)), j = 1..H
  phi <- .7
  H <- 10
  sh <- make_shocks(diag(c(0, 0, phi)), c(0, 0, .01))
  fan <- dk_fan_chart(.9, .03, .03, 0, shocks = sh, n_sim = 20000, horizon = H, seed = 1)
  last <- fan$simulations[, H + 1]
  right <- .01 * sqrt(sum(((1 - phi^(1:H)) / (1 - phi))^2))
  expect_equal(sd(last), right, tolerance = .02)
  expect_equal(unname(fan$quantiles["q90", H + 1]), .9 + qnorm(.9) * right, tolerance = .005)
  expect_equal(median(last), .9, tolerance = .005)
  expect_equal(mean(last), .9, tolerance = .005)
})

test_that("the fan matches a separate simulation of the VAR in levels", {
  set.seed(11)
  A0 <- rbind(c(.6, -.2, 0), c(.1, .8, 0), c(.3, 0, .6))
  y <- matrix(0, 300, 3)
  for (t in 2:300) y[t, ] <- A0 %*% y[t - 1, ] + rnorm(3, 0, c(.012, .006, .008))
  sh <- dk_estimate_shocks(.04 + y[, 1], .03 + y[, 2], y[, 3] - .01)
  # Start the VAR at its own mean and use that mean as the baseline
  A <- sh$var_coefficients
  mu <- drop(solve(diag(3) - A, sh$var_intercepts))
  N <- 20000
  H <- 10
  fan <- dk_fan_chart(.9, mu[[2]], mu[[1]], mu[[3]], shocks = sh, n_sim = N,
                      horizon = H, seed = 1)

  set.seed(2)
  half <- chol(sh$vcov)
  state <- matrix(mu, N, 3, byrow = TRUE)
  gdp <- rep(1, N)
  debt <- rep(.9, N)
  for (t in 1:H) {
    state <- t(sh$var_intercepts + A %*% t(state)) + matrix(rnorm(3 * N), N) %*% half
    gdp <- gdp * (1 + state[, 1])
    debt <- debt * (1 + state[, 2]) - state[, 3] * gdp
  }
  right <- debt / gdp
  probs <- c(.1, .25, .5, .75, .9)
  expect_equal(unname(fan$quantiles[, H + 1]), unname(quantile(right, probs)), tolerance = .01)
  expect_equal(mean(fan$simulations[, H + 1]), mean(right), tolerance = .01)
  expect_equal(median(right), fan$baseline[H + 1], tolerance = .01)
})

test_that("shocks without persistence give the bands as before", {
  sh <- make_shocks(matrix(0, 3, 3), c(.015, .01, .01))
  a <- dk_fan_chart(.9, .03, .04, 0, shocks = sh, n_sim = 500, seed = 1)
  b <- dk_fan_chart(.9, .03, .04, 0, shock_vcov = sh$vcov, n_sim = 500, seed = 1)
  expect_equal(a$simulations, b$simulations)

  # By hand: independent draws in the documented order
  set.seed(1)
  e <- array(matrix(rnorm(500 * 5 * 3), ncol = 3) %*% diag(c(.015, .01, .01)), c(500, 5, 3))
  d <- rep(.9, 500)
  for (t in 1:5) d <- d * (1.03 + e[, t, 2]) / (1.04 + e[, t, 1]) - e[, t, 3]
  expect_equal(a$simulations[, 6], d)
})

test_that("bootstrapped residuals run through the VAR as well", {
  phi <- .7
  sh <- make_shocks(diag(c(0, 0, phi)), c(0, 0, .01))
  sh$bootstrap <- TRUE
  sh$residuals <- cbind(0, 0, c(-.01, .01))
  fan <- dk_fan_chart(.9, .03, .03, 0, shocks = sh, n_sim = 20000, horizon = 10, seed = 1)
  right <- .01 * sqrt(sum(((1 - phi^(1:10)) / (1 - phi))^2))
  expect_equal(sd(fan$simulations[, 11]), right, tolerance = .02)
})

test_that("an explosive VAR gives a warning", {
  sh <- make_shocks(diag(c(.5, 1.1, .5)), c(.01, .01, .01))
  expect_warning(dk_fan_chart(.9, .03, .03, 0, shocks = sh, n_sim = 10), "not stationary")
})

test_that("a shock can be switched off", {
  v <- diag(c(4e-4, 0, 0))
  fan <- dk_fan_chart(.9, .03, .04, 0, shock_vcov = v, n_sim = 20000, horizon = 1, seed = 1)
  g <- .9 * 1.03 / fan$simulations[, 2] - 1
  expect_equal(c(mean(g), sd(g)), c(.04, .02), tolerance = .02)
  expect_error(dk_fan_chart(.9, .03, .04, 0, shock_vcov = diag(c(1, -1, 1))), "negative eigenvalue")
  expect_error(dk_fan_chart(.9, .03, .04, 0, shock_vcov = matrix(1:9, 3)), "symmetric")
})

test_that("dk_estimate_shocks() explains when a VAR cannot be estimated", {
  set.seed(1)
  f <- function(n, r = rnorm(n, .03, .01), ...) {
    dk_estimate_shocks(rnorm(n, .02, .01), r, rnorm(n, 0, .01), ...)
  }
  expect_error(f(5), "at least 6 years")
  expect_error(f(5, method = "bootstrap"), "at least 6 years")
  expect_error(f(20, r = rep(.03, 20)), "constant")
  # The suggested way out works, including in the fan chart
  flat <- f(20, r = rep(.03, 20), method = "normal")
  expect_equal(flat$vcov[2, 2], 0)
  expect_no_error(dk_fan_chart(.9, .03, .04, 0, shocks = flat, n_sim = 10))
  expect_true(all(is.finite(f(6)$vcov)))
  expect_no_error(suppressWarnings(dk_fan_chart(.9, .03, .04, 0, shocks = f(6), n_sim = 10)))
})

test_that("dk_estimate_shocks() uses years to order the data", {
  s <- dk_sample_data()
  o <- 20:1
  a <- dk_estimate_shocks(s$gdp_growth, s$interest_rate, s$primary_balance, years = s$years)
  b <- dk_estimate_shocks(s$gdp_growth[o], s$interest_rate[o], s$primary_balance[o],
                          years = s$years[o])
  expect_equal(b$var_coefficients, a$var_coefficients)
  expect_equal(b$vcov, a$vcov)
})

test_that("S1 is rated with its own thresholds from the 2012 report", {
  # r = g and debt on target, so both gaps are minus the structural balance
  rate <- function(gap) {
    z <- suppressWarnings(dk_sustainability_gap(.6, -gap, .02, .02))
    expect_equal(c(z$S1, z$S2), c(gap, gap))
    c(z$risk_S1, z$risk_S2)
  }
  # Fiscal Sustainability Report 2012: S1 0 and 3 pp, S2 2 and 6 pp
  expect_equal(rate(-.001), c("low", "low"))
  expect_equal(rate(.01), c("medium", "low"))
  expect_equal(rate(.025), c("medium", "medium"))
  expect_equal(rate(.035), c("high", "medium"))
  expect_equal(rate(.061), c("high", "high"))
})

test_that("S1 reaches the target when ageing costs step up as S2 assumes", {
  for (r in c(.01, .03, .05)) {
    z <- dk_sustainability_gap(.9, -.01, .03, r, ageing_costs = .03,
                               target_debt = .6, target_year = 10, indicator = "S1")
    d <- .9
    for (t in 1:10) d <- d * (1 + r) / 1.03 - (-.01 + z$S1 - .03)
    expect_equal(d, .6)
  }
})

test_that("dk_sustainability_gap() refuses growth of -100%", {
  expect_error(dk_sustainability_gap(.9, 0, -1, .02), "greater than -1")
})

test_that("a stress is a stress whichever sign it is given", {
  f <- function(x) {
    dk_stress_test(.9, .04, .03, .01, growth_shock = x, pb_shock = x)$terminal
  }
  expect_equal(f(.01), f(-.01))
  # Two years at 2% growth, then at the 3% baseline; likewise a balance of 0
  path <- function(g, pb) {
    d <- .9
    for (t in 1:5) d <- d * 1.04 / (1 + g[t]) - pb[t]
    d
  }
  expect_equal(f(.01)[["growth"]], path(c(.02, .02, .03, .03, .03), rep(.01, 5)))
  expect_equal(f(.01)[["primary_balance"]], path(rep(.03, 5), c(0, 0, .01, .01, .01)))
})

test_that("a projection prints the stabilising balance for a stated debt level", {
  p <- dk_project(.5, .06, .02, -.06, horizon = 10)
  out <- cli::cli_fmt(print(p))
  now <- (.06 - .02) / 1.02 * .5
  end <- (.06 - .02) / 1.02 * p$debt_path[11]
  expect_true(any(grepl(sprintf("at initial debt: %.0f%%", 100 * now), out)))
  expect_true(any(grepl(sprintf("at terminal debt: %.1f%%", 100 * end), out)))
})

test_that("dk_decompose() puts years in order first", {
  s <- dk_sample_data()
  set.seed(1)
  for (o in list(20:1, sample(20))) {
    dec <- dk_decompose(s$debt[o], s$interest_rate[o], s$gdp_growth[o],
                        s$primary_balance[o], s$years[o])$data
    expect_equal(dec$year, 2005:2023)
    expect_equal(dec$change, diff(s$debt))
    expect_equal(dec$interest_effect,
                 s$interest_rate[-1] / (1 + s$gdp_growth[-1]) * s$debt[-20])
  }
  expect_error(dk_decompose(c(.5, .6), c(.1, .1), c(.1, .1), c(0, 0), c(2020, 2020)),
               "duplicates")
})

test_that("every plot method takes a title", {
  s <- dk_sample_data()
  bohn <- function(...) dk_bohn_test(s$primary_balance, s$debt, ...)
  proj <- dk_project(.9, .03, .04, .01)
  objects <- list(
    proj,
    dk_decompose(s$debt, s$interest_rate, s$gdp_growth, s$primary_balance, s$years),
    dk_fan_chart(.9, .03, .04, 0, shock_vcov = diag(3) * 1e-4, n_sim = 10),
    dk_stress_test(.9, .03, .04, .01),
    dk_compare(A = proj),
    dk_gfn(.9, .03, 7, -.02, gdp_growth = .04),
    bohn(), bohn(method = "quadratic"), bohn(method = "rolling", window = 10)
  )
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  for (x in objects) expect_no_error(plot(x, main = "My title"))
  for (x in objects) {
    expect_no_error(plot(x, xlab = "X", ylab = "Y", ylim = c(-1, 2), lwd = 1))
  }
  # The setting is used, not just accepted
  plot(objects[[1]], ylim = c(0, 200), yaxs = "i")
  expect_equal(par("usr")[3:4], c(0, 200))
})
