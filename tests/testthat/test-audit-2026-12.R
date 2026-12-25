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
