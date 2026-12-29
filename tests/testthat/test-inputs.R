# Input that used to give an answer without a word.

d <- dk_sample_data()

test_that("percentages are not taken for decimals", {
  expect_warning(dk_project(90, 4, 3, 1), "look like percentages")
  expect_warning(dk_project(.9, 4, .03, .01), "interest_rate.* looks like a percentage")
  expect_warning(dk_gfn(.9, 3, primary_balance = 0, gdp_growth = .03, share_due = .2), "percentage")
  expect_warning(dk_stress_test(.9, .03, 2, 0), "percentage")
  expect_warning(dk_stress_test(.9, .03, .04, 0, contingent_shock = 10), "contingent_shock.* percentage")
  expect_warning(dk_stress_test(.9, .03, .04, 0, exchange_shock = 15, fx_share = .2), "exchange_shock.* percentage")
  expect_warning(dk_stress_test(.9, .03, .04, 0, exchange_shock = 3, fx_share = .2), "exchange_shock.* percentage")
  # In a crisis the price of foreign currency can double
  expect_no_warning(dk_stress_test(.9, .03, .04, 0, exchange_shock = 1, fx_share = .2))
  expect_warning(dk_heat_map(90, .1), "percentage")
  expect_warning(dk_heat_map(.9, .1, list(fx_share = 30)), "fx_share")
  expect_warning(dk_rg(4, .03), "percentage")
  expect_warning(dk_sustainability_gap(.9, 1, .01, .02), "structural_balance")
  # A share of the debt cannot be outside 0 to 1
  expect_error(dk_stress_test(.9, .03, .04, 0, fx_share = 20), "between 0 and 1")
  expect_error(dk_stress_test(.9, .03, .04, 0, fx_share = -.2), "between 0 and 1")
  # Debt of 260% of GDP and inflation of 60% are real
  expect_no_warning(dk_project(2.6, .5, .6, -.03))
})

test_that("a horizon too long to count is refused", {
  expect_error(dk_project(.9, .03, .04, 0, horizon = 1e10), "single positive integer")
})

test_that("growth of -100% or less is refused everywhere", {
  expect_error(dk_project(.9, .03, -1, 0), "greater than -1")
  expect_error(dk_stress_test(.9, .03, -1, 0), "greater than -1")
  expect_error(dk_fan_chart(.9, .03, -1.5, 0, shock_vcov = diag(3) * 1e-4), "greater than -1")
  expect_error(dk_rg(.03, -1), "greater than -1")
})

test_that("a missing year is not read as a one-year change", {
  expect_error(
    dk_decompose(d$debt[-5], d$interest_rate[-5], d$gdp_growth[-5], d$primary_balance[-5], d$years[-5]),
    "gap between 2007 and 2009"
  )
  expect_error(
    dk_estimate_shocks(d$gdp_growth[-5], d$interest_rate[-5], d$primary_balance[-5], years = d$years[-5]),
    "gap between 2007 and 2009"
  )
  expect_error(
    dk_estimate_shocks(d$gdp_growth, d$interest_rate, d$primary_balance, years = c(NA, d$years[-1])),
    "must not contain NA"
  )
})

test_that("a value on a benchmark is medium, as in the IMF's tables", {
  rate <- function(x, type) {
    unlist(dk_heat_map(x[1], x[2], list(nonresident_share = x[3], change_st_debt = x[4]), type)$ratings)
  }
  # IMF (2013), paragraph 7 and Tables 5a, 5b and 7
  low  <- list(ae = c(.60, .15, .30, .010), em = c(.50, .10, .15, .005))
  high <- list(ae = c(.85, .20, .45, .015), em = c(.70, .15, .45, .010))
  for (type in c("ae", "em")) {
    expect_setequal(rate(low[[type]] - 1e-6, type), "low")
    expect_setequal(rate(low[[type]], type), "medium")
    expect_setequal(rate(high[[type]], type), "medium")
    expect_setequal(rate(high[[type]] + 1e-6, type), "high")
  }
})

test_that("bootstrapped shocks have the covariance matrix that is reported", {
  s <- dk_estimate_shocks(d$gdp_growth, d$interest_rate, d$primary_balance, method = "bootstrap")
  fan <- dk_fan_chart(0, 0, 0, 0, shocks = s, n_sim = 2e5, horizon = 1, seed = 1)
  # With no debt, the first year is the primary balance shock with its sign changed
  expect_equal(var(fan$simulations[, 2]), s$vcov["primary_balance", "primary_balance"], tolerance = .02)
  expect_equal(crossprod(s$residuals) / (19 - 4), s$vcov, ignore_attr = TRUE)
})

test_that("a rolling window too short for a standard error is refused", {
  expect_error(dk_bohn_test(d$primary_balance, d$debt, method = "rolling", window = 2), "at least 3")
  expect_error(dk_bohn_test(d$primary_balance, d$debt, data.frame(a = d$gdp_growth, b = d$interest_rate),
                            method = "rolling", window = 4), "at least 5")
})

test_that("an exchange rate shock that does nothing is pointed out", {
  expect_output(print(dk_stress_test(.9, .03, .04, 0)), "no effect because fx_share is 0")
  expect_no_match(paste(capture.output(print(dk_stress_test(.9, .03, .04, 0, fx_share = .2))), collapse = " "),
                  "no effect")
})

test_that("quantile levels are sorted and used once, and named in the legend", {
  fan <- dk_fan_chart(.9, .03, .03, 0, shock_vcov = diag(3) * 1e-4, n_sim = 100, confidence = c(.9, .1, .1), seed = 1)
  expect_equal(rownames(fan$quantiles), c("q10", "q90"))
  expect_equal(vapply(c(1, 2.5, 12, 23, 50, 91), ordinal, ""), c("1st", "2.5th", "12th", "23rd", "50th", "91st"))
})
