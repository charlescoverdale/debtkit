test_that("dk_gfn returns data.frame with correct columns", {
  result <- dk_gfn(debt = 0.90, interest_rate = 0.03,
                   share_due = 1 / 7, primary_balance = -0.02)
  expect_true(is.data.frame(result))
  expected_cols <- c("year", "primary_deficit", "interest_payments",
                     "maturing_debt", "gfn")
  expect_equal(names(result), expected_cols)
})

test_that("result has correct number of rows", {
  horizon <- 5
  result <- dk_gfn(debt = 0.90, interest_rate = 0.03,
                   share_due = 1 / 7, primary_balance = -0.02,
                   horizon = horizon)
  expect_equal(nrow(result), horizon)
})

test_that("GFN = primary deficit + interest + maturing debt", {
  result <- dk_gfn(debt = 0.90, interest_rate = 0.03,
                   share_due = 1 / 7, primary_balance = -0.02)
  reconstructed <- result$primary_deficit + result$interest_payments +
    result$maturing_debt
  expect_equal(result$gfn, reconstructed, tolerance = 1e-10)
})

test_that("an average maturity warns, and is one over it as a share of the debt", {
  expect_warning(
    rough <- dk_gfn(debt = 0.90, interest_rate = 0.03, maturity_profile = 7,
                    primary_balance = -0.02, gdp_growth = 0.04),
    "poor guide"
  )
  expect_equal(rough, dk_gfn(debt = 0.90, interest_rate = 0.03, share_due = 1 / 7,
                             primary_balance = -0.02, gdp_growth = 0.04))
  expect_error(dk_gfn(.9, .03, .5, 0, gdp_growth = 0), "share_due")
})

test_that("if all debt falls due every year, borrowing is the debt at the end of it", {
  for (g in list(.04, .12, c(.05, -.02, .03, .04, .01))) {
    res <- dk_gfn(.9, .03, share_due = 1, primary_balance = -.02, gdp_growth = g)
    proj <- dk_project(.9, .03, g, -.02, horizon = 5)
    expect_equal(res$gfn, proj$debt_path[-1])
  }
})

test_that("maturing debt follows the debt, not its starting value", {
  # Debt of 120% and a surplus of 4%: a fifth of it falls due each year
  proj <- dk_project(1.2, .03, .04, .04, horizon = 10)
  res <- dk_gfn(1.2, .03, share_due = .2, primary_balance = .04, horizon = 10, gdp_growth = .04)
  expect_equal(res$maturing_debt, .2 * proj$debt_path[1:10] / 1.04)
  # One share for each year
  s <- c(.3, .25, .2, .2, .1)
  res <- dk_gfn(1.2, .03, share_due = s, primary_balance = .04, gdp_growth = .04)
  expect_equal(res$maturing_debt, s * proj$debt_path[1:5] / 1.04)
})

test_that("debt falling due must make sense", {
  gfn <- function(...) dk_gfn(.9, .03, ..., primary_balance = 0, gdp_growth = .04)
  expect_error(gfn(c(15, 12, 10, 8, 5)), "More debt falls due in year 1 than there is")
  expect_error(gfn(c(.1, .1, .1, 2, .1)), "year 4")
  expect_error(gfn(c(.1, -.1, .1, .1, .1)), "negative")
  expect_error(gfn(share_due = 33), "between 0 and 1")
  expect_error(gfn(share_due = -.1), "between 0 and 1")
  expect_error(gfn(share_due = c(.1, .2)), "length 1 or 5")
  # A debt of 90% that all falls due in the first year, typed as it is known today
  expect_equal(gfn(c(.9, 0, 0, 0, 0))$maturing_debt[1], .9)
})

test_that("zero primary deficit and zero maturing debt gives GFN = interest only", {
  # Very long maturity so maturing debt is near zero
  result <- dk_gfn(debt = 0.90, interest_rate = 0.03,
                   maturity_profile = c(0, 0, 0, 0, 0),
                   primary_balance = 0, horizon = 5)
  # With zero maturing debt and pb=0 (deficit=0), GFN = interest only
  expect_equal(result$gfn[1], 0.03 * 0.90, tolerance = 1e-10)
  expect_equal(result$maturing_debt[1], 0, tolerance = 1e-10)
})

test_that("explicit maturity profile vector works", {
  mat <- c(0.15, 0.12, 0.10, 0.08, 0.05)
  result <- dk_gfn(debt = 0.90, interest_rate = 0.03,
                   maturity_profile = mat, primary_balance = -0.02,
                   horizon = 5)
  expect_equal(result$maturing_debt[1], 0.15, tolerance = 1e-10)
  expect_equal(result$maturing_debt[5], 0.05, tolerance = 1e-10)
})

test_that("primary deficit is negative of primary balance", {
  result <- dk_gfn(debt = 0.90, interest_rate = 0.03,
                   share_due = 1 / 7, primary_balance = -0.02,
                   horizon = 5)
  expect_equal(result$primary_deficit[1], 0.02, tolerance = 1e-10)
})

test_that("rejects non-positive scalar maturity_profile", {
  expect_error(
    dk_gfn(debt = 0.90, interest_rate = 0.03, maturity_profile = 0,
           primary_balance = -0.02),
    "maturity_profile"
  )
})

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
  profile <- c(.2, .1, .1, .05, .05)
  res <- dk_gfn(.9, r, profile, pb, gdp_growth = g)
  expect_equal(res$interest_payments, right)
  expect_equal(res$gfn, right - pb + profile)

  # With r = g and a balanced budget the ratio is flat: .05 / 1.05 * .9
  flat <- dk_gfn(.9, .05, primary_balance = 0, gdp_growth = .05, share_due = .2)
  expect_equal(flat$interest_payments, rep(.05 / 1.05 * .9, 5))
})

test_that("dk_gfn() interest is the interest effect in dk_project()", {
  g <- c(.01, .02, .03, .04, .05)
  res <- dk_gfn(1.2, .04, primary_balance = -.01, gdp_growth = g, share_due = .2)
  proj <- dk_project(1.2, .04, g, -.01, horizon = 5)
  expect_equal(res$interest_payments, proj$decomposition$interest_effect)
})

test_that("dk_gfn() says when it assumes no growth, and keeps the old path", {
  gfn <- function(...) dk_gfn(.9, .05, primary_balance = 0, share_due = .2, ...)
  expect_message(res <- gfn(), "GDP is assumed not to grow")
  expect_equal(res$interest_payments, .05 * .9 * 1.05^(0:4))
  expect_no_message(gfn(gdp_growth = .03))
  expect_error(gfn(gdp_growth = -1), "greater than -1")
  expect_error(gfn(gdp_growth = c(.01, .02)), "length 1 or 5")
})

test_that("a one-year maturity profile is not read as an average maturity", {
  expect_message(
    one <- dk_gfn(.9, .03, .15, 0, horizon = 1, gdp_growth = 0),
    "share of GDP maturing"
  )
  expect_equal(one$maturing_debt, .15)
  # 7 cannot be a share of GDP when debt is 90%, so it is still a maturity
  expect_warning(seven <- dk_gfn(.9, .03, 7, 0, horizon = 1, gdp_growth = 0), "poor guide")
  expect_equal(seven$maturing_debt, .9 / 7)
  # Debt of 230% and "2": 200% of GDP maturing, or a two-year average maturity
  expect_error(dk_gfn(2.3, .03, 2, 0, horizon = 1, gdp_growth = 0), "share_due")
  expect_error(dk_gfn(.9, .03, 7, 0, gdp_growth = 0, share_due = .2), "one of")
  expect_error(dk_gfn(.9, .03, primary_balance = 0, gdp_growth = 0), "one of")
})

test_that("the financing needs chart stacks a primary surplus below zero", {
  x <- dk_gfn(.9, .03, primary_balance = .02, gdp_growth = 0, share_due = 1 / 7)
  calls <- capture_calls(plot(x), "barplot")
  expect_length(calls, 2)
  up <- calls[[1]][[1]]
  down <- calls[[2]][[1]]
  # Year 1: surplus 2 below zero, interest 2.7 and maturing 12.86 above it
  expect_equal(up[, 1], c(0, 2.7, 90 / 7))
  expect_equal(down[, 1], c(-2, 0, 0))
  expect_lte(calls[[1]]$ylim[1], -2)
  # A deficit needs no second layer
  y <- dk_gfn(.9, .03, primary_balance = -.02, gdp_growth = 0, share_due = 1 / 7)
  expect_length(capture_calls(plot(y), "barplot"), 1)
})
