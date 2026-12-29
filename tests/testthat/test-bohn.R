test_that("dk_bohn_test returns correct class", {
  set.seed(42)
  n <- 50
  debt <- cumsum(rnorm(n, 0.01, 0.02)) + 0.6
  pb <- 0.04 * debt + rnorm(n, 0, 0.005)
  result <- dk_bohn_test(pb, debt)
  expect_s3_class(result, "dk_bohn")
})

test_that("rho is numeric scalar", {
  set.seed(42)
  n <- 50
  debt <- cumsum(rnorm(n, 0.01, 0.02)) + 0.6
  pb <- 0.04 * debt + rnorm(n, 0, 0.005)
  result <- dk_bohn_test(pb, debt)
  expect_true(is.numeric(result$rho))
  expect_length(result$rho, 1)
})

test_that("with positively correlated pb and debt, rho > 0", {
  set.seed(42)
  n <- 100
  debt <- cumsum(rnorm(n, 0.01, 0.02)) + 0.6
  pb <- 0.05 * debt + rnorm(n, 0, 0.002)
  result <- dk_bohn_test(pb, debt)
  expect_true(result$rho > 0)
})

test_that("with controls, model has correct number of coefficients", {
  set.seed(42)
  n <- 50
  debt <- cumsum(rnorm(n, 0.01, 0.02)) + 0.6
  gap <- rnorm(n, 0, 0.01)
  pb <- 0.04 * debt + 0.5 * gap + rnorm(n, 0, 0.005)
  controls <- data.frame(output_gap = gap)
  result <- dk_bohn_test(pb, debt, controls = controls)
  # intercept + debt + output_gap = 3 coefficients
  expect_length(coef(result$model), 3)
})

test_that("rolling method returns rho_ts", {
  set.seed(42)
  n <- 50
  debt <- cumsum(rnorm(n, 0.01, 0.02)) + 0.6
  pb <- 0.04 * debt + rnorm(n, 0, 0.005)
  result <- dk_bohn_test(pb, debt, method = "rolling", window = 20)
  expect_true(!is.null(result$rho_ts))
  expect_true(is.data.frame(result$rho_ts))
  expect_true("rho" %in% names(result$rho_ts))
  expect_true("rho_lower" %in% names(result$rho_ts))
  expect_true("rho_upper" %in% names(result$rho_ts))
})

test_that("rolling window gives correct number of windows", {
  set.seed(42)
  n <- 50
  debt <- cumsum(rnorm(n, 0.01, 0.02)) + 0.6
  pb <- 0.04 * debt + rnorm(n, 0, 0.005)
  window <- 20
  result <- dk_bohn_test(pb, debt, method = "rolling", window = window)
  expect_equal(nrow(result$rho_ts), n - window + 1)
})

test_that("rolling window rejects too-large window", {
  set.seed(42)
  n <- 10
  debt <- cumsum(rnorm(n, 0.01, 0.02)) + 0.6
  pb <- 0.04 * debt + rnorm(n, 0, 0.005)
  expect_error(
    dk_bohn_test(pb, debt, method = "rolling", window = 20),
    "window"
  )
})

test_that("rejects mismatched lengths", {
  expect_error(
    dk_bohn_test(c(0.01, 0.02, 0.03), c(0.5, 0.6)),
    "debt"
  )
})

test_that("OLS method has rho_ts = NULL", {
  set.seed(42)
  n <- 50
  debt <- cumsum(rnorm(n, 0.01, 0.02)) + 0.6
  pb <- 0.04 * debt + rnorm(n, 0, 0.005)
  result <- dk_bohn_test(pb, debt, method = "ols")
  expect_null(result$rho_ts)
})

test_that("print runs without error", {
  set.seed(42)
  n <- 50
  debt <- cumsum(rnorm(n, 0.01, 0.02)) + 0.6
  pb <- 0.04 * debt + rnorm(n, 0, 0.005)
  result <- dk_bohn_test(pb, debt)
  expect_no_error(print(result))
})

test_that("plot runs without error for ols", {
  set.seed(42)
  n <- 50
  debt <- cumsum(rnorm(n, 0.01, 0.02)) + 0.6
  pb <- 0.04 * debt + rnorm(n, 0, 0.005)
  result <- dk_bohn_test(pb, debt, method = "ols")
  expect_no_error(plot(result))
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

test_that("the quadratic method gives the response at current debt", {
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
  # rho is still the coefficient on debt
  expect_equal(b$rho, coef(lm(y ~ d + I(d^2)))[["d"]])
  expect_lt(b$response, 0)

  # Flat at zero debt and rising after: rho is about 0, the response is not
  y2 <- .10 * d^2 + rnorm(40, 0, .001)
  b2 <- dk_bohn_test(y2, d, method = "quadratic")
  expect_gt(b2$rho_pvalue, .05)
  expect_lt(b2$response_pvalue, .001)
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

test_that("the result gives no verdict, and says that p-values are often too low", {
  s <- bohn_data()
  b <- dk_bohn_test(s$pb, s$debt)
  expect_false(any(c("sustainable", "t_critical") %in% names(b)))
  out <- paste(cli::cli_fmt(print(b)), collapse = " ")
  expect_match(out, "often too low")
  expect_no_match(out, "[Ss]ustainable|[Ee]vidence")
})

test_that("the usual test finds too many responses, as the help page says", {
  # 5% two-sided is 2.5% on the positive side. See paper/bohn_size.R
  set.seed(20)
  found <- replicate(400, {
    noise <- as.numeric(stats::arima.sim(list(ar = .5), 51, sd = .017))
    debt <- .6
    for (t in 1:51) debt[t + 1] <- debt[t] * (.99 + rnorm(1, 0, .02)) - noise[t]
    b <- dk_bohn_test(noise[2:51], debt[2:51])
    b$rho > 0 && b$rho_pvalue < .05
  })
  expect_gt(mean(found), .08)
})

test_that("a control named like the function's own columns gives a clear error", {
  s <- bohn_data()
  expect_error(dk_bohn_test(s$pb, s$debt, controls = data.frame(debt = s$debt^2)), "another name")
})
