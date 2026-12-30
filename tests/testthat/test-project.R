test_that("dk_project returns correct class", {
  inp <- make_baseline_inputs()
  proj <- dk_project(inp$debt, inp$interest_rate, inp$gdp_growth,
                     inp$primary_balance)
  expect_s3_class(proj, "dk_projection")
})

test_that("debt_path has length horizon + 1", {
  inp <- make_baseline_inputs()
  proj <- dk_project(inp$debt, inp$interest_rate, inp$gdp_growth,
                     inp$primary_balance, horizon = 10)
  expect_length(proj$debt_path, 11)
})

test_that("debt_path[1] equals initial debt", {
  inp <- make_baseline_inputs()
  proj <- dk_project(inp$debt, inp$interest_rate, inp$gdp_growth,
                     inp$primary_balance)
  expect_equal(proj$debt_path[1], inp$debt)
})

test_that("with r=g and pb=0, debt stays constant", {
  proj <- dk_project(debt = 0.80, interest_rate = 0.03, gdp_growth = 0.03,
                     primary_balance = 0, horizon = 5)
  expect_equal(proj$debt_path, rep(0.80, 6), tolerance = 1e-10)
})

test_that("with r>g and pb=0, debt grows", {
  proj <- dk_project(debt = 0.80, interest_rate = 0.05, gdp_growth = 0.03,
                     primary_balance = 0, horizon = 5)
  expect_true(all(diff(proj$debt_path) > 0))
})

test_that("with primary surplus, debt declines", {
  proj <- dk_project(debt = 0.80, interest_rate = 0.03, gdp_growth = 0.03,
                     primary_balance = 0.05, horizon = 5)
  expect_true(all(diff(proj$debt_path) < 0))
})

test_that("decomposition effects sum to change", {
  inp <- make_baseline_inputs()
  proj <- dk_project(inp$debt, inp$interest_rate, inp$gdp_growth,
                     inp$primary_balance, horizon = 5)
  dec <- proj$decomposition
  reconstructed <- dec$interest_effect + dec$growth_effect +
    dec$primary_balance_effect + dec$sfa_effect
  expect_equal(reconstructed, dec$change, tolerance = 1e-10)
})

test_that("snowball_effect equals interest + growth effects", {
  inp <- make_baseline_inputs()
  proj <- dk_project(inp$debt, inp$interest_rate, inp$gdp_growth,
                     inp$primary_balance, horizon = 5)
  dec <- proj$decomposition
  expect_equal(dec$snowball_effect, dec$interest_effect + dec$growth_effect,
               tolerance = 1e-10)
})

test_that("scalar inputs recycled correctly", {
  proj <- dk_project(debt = 0.60, interest_rate = 0.04, gdp_growth = 0.03,
                     primary_balance = 0.01, horizon = 5)
  expect_length(proj$inputs$interest_rate, 5)
  expect_true(all(proj$inputs$interest_rate == 0.04))
})

test_that("vector inputs work", {
  r <- c(0.03, 0.04, 0.05, 0.04, 0.03)
  g <- c(0.02, 0.03, 0.04, 0.03, 0.02)
  pb <- c(0.01, 0.01, 0.02, 0.01, 0.01)
  proj <- dk_project(debt = 0.60, interest_rate = r, gdp_growth = g,
                     primary_balance = pb, horizon = 5)
  expect_s3_class(proj, "dk_projection")
  expect_length(proj$debt_path, 6)
})

test_that("SFA affects debt path", {
  proj_no_sfa <- dk_project(0.60, 0.04, 0.03, 0.01, sfa = 0, horizon = 5)
  proj_sfa <- dk_project(0.60, 0.04, 0.03, 0.01, sfa = 0.02, horizon = 5)
  expect_true(proj_sfa$debt_path[6] > proj_no_sfa$debt_path[6])
})

test_that("date parameter stores and uses years", {
  proj <- dk_project(0.60, 0.04, 0.03, 0.01, horizon = 5,
                     date = as.Date("2020-01-01"))
  expect_equal(proj$decomposition$year, 2021:2025)
})

test_that("rejects non-numeric debt", {
  expect_error(
    dk_project("a", 0.04, 0.03, 0.01),
    "debt"
  )
})

test_that("rejects negative horizon", {
  expect_error(
    dk_project(0.60, 0.04, 0.03, 0.01, horizon = -1),
    "horizon"
  )
})

test_that("rejects wrong-length vector inputs", {
  expect_error(
    dk_project(0.60, c(0.04, 0.05), 0.03, 0.01, horizon = 5),
    "interest_rate"
  )
})

test_that("rejects gdp_growth <= -1", {
  expect_error(
    dk_project(0.60, 0.04, -1, 0.01, horizon = 5),
    "gdp_growth"
  )
})

test_that("decomposition has correct number of rows", {
  proj <- dk_project(0.60, 0.04, 0.03, 0.01, horizon = 7)
  expect_equal(nrow(proj$decomposition), 7)
})

test_that("print runs without error", {
  proj <- dk_project(0.60, 0.04, 0.03, 0.01)
  expect_no_error(print(proj))
})

test_that("summary runs without error", {
  proj <- dk_project(0.60, 0.04, 0.03, 0.01)
  expect_no_error(summary(proj))
})

test_that("plot runs without error", {
  proj <- dk_project(0.60, 0.04, 0.03, 0.01)
  expect_no_error(plot(proj))
})

test_that("a projection prints the stabilising balance for a stated debt level", {
  p <- dk_project(.5, .06, .02, -.06, horizon = 10)
  out <- cli::cli_fmt(print(p))
  now <- (.06 - .02) / 1.02 * .5
  end <- (.06 - .02) / 1.02 * p$debt_path[11]
  expect_true(any(grepl(sprintf("at initial debt and first-year rates: %.0f%%", 100 * now), out)))
  expect_true(any(grepl(sprintf("at terminal debt and last-year rates: %.1f%%", 100 * end), out)))
})

test_that("the stabilising balance at terminal debt uses the last year's rates", {
  # Interest climbs from 1 to 5 per cent with growth of 3 per cent. The average rate
  # equals growth, so with averages the balance was 0 while debt was about to rise
  p <- dk_project(debt = 1, interest_rate = seq(0.01, 0.05, 0.01), gdp_growth = 0.03,
                  primary_balance = 0, horizon = 5)
  end <- p$debt_path[6]
  needed <- 100 * (0.05 - 0.03) / 1.03 * end
  expect_gt(needed, 1.9)
  out <- cli::cli_fmt(print(p))
  expect_true(any(grepl(sprintf("last-year rates: %.1f%%", needed), out)))
  expect_true(any(grepl(sprintf("first-year rates: %.1f%%", 100 * (0.01 - 0.03) / 1.03), out)))
  # That balance does hold debt where it is
  held <- dk_project(end, 0.05, 0.03, needed / 100, horizon = 3)
  expect_equal(held$debt_path, rep(end, 4))
})
