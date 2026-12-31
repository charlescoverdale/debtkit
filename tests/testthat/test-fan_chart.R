test_that("dk_fan_chart returns correct class", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb)
  fan <- dk_fan_chart(0.90, 0.03, 0.02, -0.02, shocks = shocks,
                      n_sim = 100, horizon = 5, seed = 42)
  expect_s3_class(fan, "dk_fan")
})

test_that("simulations matrix has correct dimensions", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb)
  n_sim <- 200
  horizon <- 7
  fan <- dk_fan_chart(0.90, 0.03, 0.02, -0.02, shocks = shocks,
                      n_sim = n_sim, horizon = horizon, seed = 42)
  expect_equal(dim(fan$simulations), c(n_sim, horizon + 1))
})

test_that("quantiles matrix has correct dimensions", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb)
  conf <- c(0.10, 0.25, 0.50, 0.75, 0.90)
  horizon <- 5
  fan <- dk_fan_chart(0.90, 0.03, 0.02, -0.02, shocks = shocks,
                      n_sim = 100, horizon = horizon, confidence = conf,
                      seed = 42)
  expect_equal(dim(fan$quantiles), c(length(conf), horizon + 1))
})

test_that("baseline has correct length", {
  fan <- dk_fan_chart(0.90, 0.03, 0.02, -0.02, shock_vcov = diag(3) * 1e-4,
                      n_sim = 50, horizon = 8, seed = 42)
  expect_length(fan$baseline, 9)
})

test_that("with seed, results are reproducible", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb)
  fan1 <- dk_fan_chart(0.90, 0.03, 0.02, -0.02, shocks = shocks,
                       n_sim = 100, horizon = 5, seed = 123)
  fan2 <- dk_fan_chart(0.90, 0.03, 0.02, -0.02, shocks = shocks,
                       n_sim = 100, horizon = 5, seed = 123)
  expect_equal(fan1$simulations, fan2$simulations)
})

test_that("with no shocks, all paths equal the baseline and a warning says so", {
  expect_warning(
    fan <- dk_fan_chart(0.90, 0.03, 0.02, -0.02,
                        n_sim = 50, horizon = 5, seed = 42),
    "every simulated path is the baseline"
  )
  for (i in seq_len(50)) {
    expect_equal(fan$simulations[i, ], fan$baseline, tolerance = 1e-10)
  }
})

test_that("prob_above values are between 0 and 1", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb)
  fan <- dk_fan_chart(0.90, 0.03, 0.02, -0.02, shocks = shocks,
                      n_sim = 200, horizon = 5, seed = 42)
  for (nm in names(fan$prob_above)) {
    expect_true(fan$prob_above[[nm]] >= 0)
    expect_true(fan$prob_above[[nm]] <= 1)
  }
})

test_that("all simulations start at initial debt", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb)
  fan <- dk_fan_chart(0.75, 0.03, 0.02, -0.02, shocks = shocks,
                      n_sim = 100, horizon = 5, seed = 42)
  expect_true(all(fan$simulations[, 1] == 0.75))
})

test_that("baseline starts at initial debt", {
  fan <- dk_fan_chart(0.60, 0.03, 0.02, -0.02, shock_vcov = diag(3) * 1e-4,
                      n_sim = 10, horizon = 5, seed = 42)
  expect_equal(fan$baseline[1], 0.60)
})

test_that("print runs without error", {
  fan <- dk_fan_chart(0.90, 0.03, 0.02, -0.02, shock_vcov = diag(3) * 1e-4,
                      n_sim = 50, horizon = 5, seed = 42)
  expect_no_error(print(fan))
})

test_that("plot runs without error", {
  set.seed(1)
  n <- 30
  g <- rnorm(n, 0.02, 0.015)
  r <- rnorm(n, 0.03, 0.01)
  pb <- rnorm(n, -0.02, 0.01)
  shocks <- dk_estimate_shocks(g, r, pb)
  fan <- dk_fan_chart(0.90, 0.03, 0.02, -0.02, shocks = shocks,
                      n_sim = 100, horizon = 5, seed = 42)
  expect_no_error(plot(fan))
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

test_that("a seed holds for the call only", {
  fan <- function(seed) dk_fan_chart(.9, .03, .04, 0, shock_vcov = diag(3) * 1e-4, n_sim = 50, seed = seed)
  set.seed(7)
  a <- rnorm(3)
  set.seed(7)
  one <- fan(1)
  expect_equal(rnorm(3), a)
  # The numbers are those of set.seed()
  set.seed(1)
  expect_equal(fan(NULL)$simulations, one$simulations)
  expect_equal(fan(1), one)
})
