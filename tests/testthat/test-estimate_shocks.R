test_that("dk_estimate_shocks returns correct class", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb)
  expect_s3_class(shocks, "dk_shocks")
})

test_that("vcov is 3x3 matrix", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb)
  expect_true(is.matrix(shocks$vcov))
  expect_equal(dim(shocks$vcov), c(3, 3))
})

test_that("vcov is positive semi-definite", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb)
  eigenvalues <- eigen(shocks$vcov, symmetric = TRUE)$values
  expect_true(all(eigenvalues >= -1e-10))
})

test_that("means has 3 elements", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb)
  expect_length(shocks$means, 3)
  expect_equal(names(shocks$means),
               c("growth", "interest_rate", "primary_balance"))
})

test_that("var method returns var_coefficients", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb, method = "var")
  expect_true(!is.null(shocks$var_coefficients))
  expect_true(is.matrix(shocks$var_coefficients))
  expect_equal(dim(shocks$var_coefficients), c(3, 3))
})

test_that("normal method works", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb, method = "normal")
  expect_s3_class(shocks, "dk_shocks")
  expect_equal(shocks$method, "normal")
  expect_null(shocks$var_coefficients)
  expect_null(shocks$residuals)
})

test_that("normal method vcov matches sample covariance", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb, method = "normal")
  expected_vcov <- cov(cbind(g, r, pb))
  expect_equal(unname(shocks$vcov), unname(expected_vcov), tolerance = 1e-10)
})

test_that("rejects mismatched lengths", {
  expect_error(
    dk_estimate_shocks(rnorm(30, 0, .01), rnorm(25, 0, .01), rnorm(30, 0, .01)),
    "interest_rate"
  )
})

test_that("rejects too-short inputs", {
  expect_error(
    dk_estimate_shocks(rnorm(3), rnorm(3), rnorm(3)),
    "gdp_growth"
  )
})

test_that("print runs without error", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb)
  expect_no_error(print(shocks))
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
