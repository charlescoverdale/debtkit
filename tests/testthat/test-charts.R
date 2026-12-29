# The range of the axis that each chart draws
limits <- function(x, ...) {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  plot(x, ...)
  graphics::par("usr")[3:4]
}

test_that("a projection keeps the reference lines in view without starting at zero", {
  proj <- dk_project(debt = 0.90, interest_rate = 0.04, gdp_growth = 0.03,
                     primary_balance = 0.01, horizon = 10)
  lim <- limits(proj)
  expect_gt(lim[1], 40)
  expect_lt(lim[1], 60)
  expect_gt(lim[2], 90)

  low <- dk_project(debt = 0.30, interest_rate = 0.04, gdp_growth = 0.03,
                    primary_balance = 0, horizon = 5)
  expect_lt(limits(low)[1], 30)
})

test_that("stress test paths take up more than half of the height", {
  st <- dk_stress_test(debt = 0.90, interest_rate = 0.04, gdp_growth = 0.03,
                       primary_balance = 0.01, horizon = 5)
  paths <- 100 * as.matrix(st$scenarios[-1])
  lim <- limits(st)
  expect_lt(lim[1], min(paths))
  expect_gt(lim[2], max(paths))
  expect_gt(diff(range(paths)) / diff(lim), 0.5)
  expect_equal(limits(st, ylim = c(0, 200), yaxs = "i"), c(0, 200))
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
    dk_gfn(.9, .03, primary_balance = -.02, gdp_growth = .04, share_due = .2),
    bohn(), bohn(method = "quadratic"), bohn(method = "rolling", window = 20)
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

test_that("the fan chart legend names every band in the shade it has on the page", {
  fan <- dk_fan_chart(.9, .03, .04, 0, shock_vcov = diag(3) * 1e-4, n_sim = 50, seed = 1)
  key <- capture_calls(plot(fan), "legend")[[1]]
  band <- grepl("percentile", key$legend)
  expect_equal(key$legend[band], c("10th to 90th percentile", "25th to 75th percentile"))
  # The inner band lies on top of the outer one: 1 - (1 - 0.15) * (1 - 0.25)
  alpha <- grDevices::col2rgb(key$col[band], alpha = TRUE)["alpha", ] / 255
  expect_equal(unname(alpha), c(0.15, 0.3625), tolerance = 0.01)
  expect_length(key$lwd, length(key$legend))

  line <- dk_fan_chart(.9, .03, .04, 0, shock_vcov = diag(3) * 1e-4, n_sim = 50, confidence = 0.5, seed = 1)
  expect_false(any(grepl("percentile", capture_calls(plot(line), "legend")[[1]]$legend)))
})
