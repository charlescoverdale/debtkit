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
