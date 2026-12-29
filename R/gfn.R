#' Gross Financing Needs
#'
#' Computes gross financing needs (GFN) as a share of GDP over a projection
#' horizon. GFN represents the total amount of new borrowing a government
#' requires each year to cover its primary deficit, interest payments, and
#' maturing debt:
#'
#' \deqn{GFN_t = -pb_t + \frac{r_t}{1 + g_t} d_{t-1} + m_t}{GFN(t) = -pb(t) + r(t) / (1 + g(t)) * d(t-1) + m(t)}
#'
#' where \eqn{pb} is the primary balance (positive = surplus), \eqn{r} is the
#' effective interest rate, \eqn{g} is nominal GDP growth, \eqn{d_{t-1}}{d(t-1)}
#' is debt-to-GDP at the end of the previous year, and \eqn{m} is maturing debt
#' as a share of GDP. Interest is paid on last year's debt but divided by this
#' year's GDP, hence the \eqn{1 + g_t}{1 + g(t)}. Debt follows the same equation
#' as in [dk_project()], without a stock-flow adjustment, so interest here equals
#' the interest effect in [dk_project()] and [dk_decompose()].
#'
#' @section Maturing debt:
#' This is usually the largest part, and the result is only as good as what you put
#' in. There are three ways to give it, best first:
#'
#' * `share_due`: the share of the debt that falls due within a year, 0.33 for a
#'   third. Most debt offices publish it. Each year it is applied to the debt at the
#'   end of the year before, divided by \eqn{1 + g_t}{1 + g(t)} like the interest. If
#'   all debt falls due every year, financing needs equal the debt at the end of the
#'   year in [dk_project()].
#' * `maturity_profile` with one number for each year: the debt that falls due, as a
#'   share of that year's GDP. A profile of today's debt leaves out what is borrowed
#'   from now on and falls due before the horizon, short bills above all, so later
#'   years come out too low.
#' * `maturity_profile` with a single number: the average maturity in years. The
#'   function then takes one over that number as `share_due`, and gives a warning,
#'   because an average does not say how much falls due soon. If the debt falls due
#'   in equal amounts over N years, its average maturity is M = (N + 1) / 2 and the
#'   right share is 1 / (2M - 1), about half of 1 / M. With many short bills
#'   the error goes the other way: US marketable debt had an average maturity of 5.9
#'   years on 30 September 2025, which gives 17 per cent, and 33 per cent of it fell
#'   due within a year (US Treasury, Monthly Statement of the Public Debt, table 3).
#'
#' Bills that are rolled over several times in a year count once.
#'
#' @section Growth:
#' Without `gdp_growth`, GDP is assumed not to grow (\eqn{g = 0}). If GDP does
#' grow, that overstates interest, and by more each year, so a message says so.
#'
#' @param debt Numeric scalar. Initial debt-to-GDP ratio.
#' @param interest_rate Numeric scalar or vector of length `horizon`. Effective
#'   nominal interest rate on government debt.
#' @param maturity_profile Numeric vector of length `horizon`: the debt maturing in
#'   each year as a share of GDP. Or a single number, the average maturity in years,
#'   which is a rough guide and gives a warning. With `horizon = 1` a single value
#'   could mean either. A value below 1 and no larger than `debt` is then read as the
#'   share of GDP maturing, with a message; a value of 1 or more and larger than
#'   `debt` as an average maturity; anything else is an error. Use `share_due` to
#'   avoid the question.
#' @param primary_balance Numeric scalar or vector of length `horizon`. Primary
#'   balance as a share of GDP (positive = surplus).
#' @param horizon Integer scalar. Projection horizon in years. Default `5`.
#' @param gdp_growth Numeric scalar or vector of length `horizon`. Nominal GDP
#'   growth rate. If `NULL` (default), GDP is assumed not to grow.
#' @param share_due Numeric scalar or vector of length `horizon`, from 0 to 1.
#'   Share of the debt at the start of each year that falls due within it, given
#'   instead of `maturity_profile`.
#'
#' @return A `data.frame` with columns:
#' \describe{
#'   \item{year}{Year index (1 to `horizon`).}
#'   \item{primary_deficit}{Primary deficit (negative of primary balance).}
#'   \item{interest_payments}{Interest payments as a share of GDP.}
#'   \item{maturing_debt}{Maturing debt as a share of GDP.}
#'   \item{gfn}{Total gross financing needs as a share of GDP.}
#' }
#'
#' @references
#' International Monetary Fund (2013). *Staff Guidance Note for Public Debt
#' Sustainability Analysis in Market-Access Countries*. IMF Policy Paper.
#' \doi{10.5089/9781498341844.007}
#'
#' @export
#' @examples
#' # A quarter of the debt falls due within a year
#' dk_gfn(debt = 0.90, interest_rate = 0.03, share_due = 0.25,
#'        primary_balance = -0.02, gdp_growth = 0.04)
#'
#' # The debt that falls due in each year, as a share of GDP
#' dk_gfn(debt = 0.90, interest_rate = 0.03,
#'        maturity_profile = c(0.15, 0.12, 0.10, 0.08, 0.05),
#'        primary_balance = -0.02, gdp_growth = 0.04)
dk_gfn <- function(debt,
                   interest_rate,
                   maturity_profile,
                   primary_balance,
                   horizon = 5,
                   gdp_growth = NULL,
                   share_due = NULL) {

  # -- Validate inputs --------------------------------------------------------
  validate_scalar(debt, "debt")
  validate_positive_integer(horizon, "horizon")
  validate_numeric_vector(interest_rate, "interest_rate")
  validate_numeric_vector(primary_balance, "primary_balance")

  if (is.null(gdp_growth)) {
    cli_inform(c(
      "i" = "No {.arg gdp_growth} given, so GDP is assumed not to grow.",
      " " = "If nominal GDP does grow, this overstates interest payments."
    ))
    gdp_growth <- 0
  }
  validate_growth(gdp_growth)
  warn_if_percent(debt = debt, interest_rate = interest_rate,
                  gdp_growth = gdp_growth, primary_balance = primary_balance)

  # -- Recycle to horizon length ----------------------------------------------
  r  <- recycle_input(interest_rate, horizon, "interest_rate")
  g  <- recycle_input(gdp_growth, horizon, "gdp_growth")
  pb <- recycle_input(primary_balance, horizon, "primary_balance")

  # -- Interpret maturity profile ---------------------------------------------
  no_profile <- missing(maturity_profile) || is.null(maturity_profile)
  if (no_profile == is.null(share_due)) {
    cli_abort(c("Give one of {.arg share_due} and {.arg maturity_profile}.",
                "i" = "{.arg share_due} is the share of the debt that falls due within a year."))
  }
  if (no_profile) {
    validate_numeric_vector(share_due, "share_due")
    if (any(share_due < 0 | share_due > 1)) {
      cli_abort("{.arg share_due} is a share of the debt, so it must be between 0 and 1. 33 per cent is {.code 0.33}.")
    }
    due <- list(share = recycle_input(share_due, horizon, "share_due"))
  } else {
    validate_numeric_vector(maturity_profile, "maturity_profile")
    due <- resolve_maturity(maturity_profile, debt, horizon)
  }

  # -- Compute GFN for each year ----------------------------------------------
  # Debt rolls forward as in dk_project(); maturing debt is refinanced, so it
  # does not change the stock. A share of last year's debt is divided by 1 + g to
  # become a share of this year's GDP, as interest is
  d <- numeric(horizon)
  d[1] <- debt

  primary_deficit   <- numeric(horizon)
  interest_payments <- numeric(horizon)
  maturing_debt     <- numeric(horizon)
  gfn               <- numeric(horizon)

  for (t in seq_len(horizon)) {
    d_t <- if (t == 1) debt else d[t]

    primary_deficit[t]   <- -pb[t]
    interest_payments[t] <- r[t] / (1 + g[t]) * d_t
    maturing_debt[t]     <- if (is.null(due$share)) due$profile[t] else due$share[t] * d_t / (1 + g[t])
    if (maturing_debt[t] > max(d_t, d_t / (1 + g[t])) + 1e-8) {
      cli_abort(c(
        "More debt falls due in year {t} than there is: {fmt_pct(maturing_debt[t])} of GDP, with debt of {fmt_pct(d_t)}.",
        "i" = "Enter decimals: {.code 0.15} for 15% of GDP."
      ))
    }
    gfn[t]               <- primary_deficit[t] + interest_payments[t] +
      maturing_debt[t]

    if (t < horizon) {
      d[t + 1] <- d_t / (1 + g[t]) + interest_payments[t] + primary_deficit[t]
    }
  }

  out <- data.frame(
    year             = seq_len(horizon),
    primary_deficit  = primary_deficit,
    interest_payments = interest_payments,
    maturing_debt    = maturing_debt,
    gfn              = gfn
  )

  structure(out, class = c("dk_gfn", "data.frame"),
            debt = debt, horizon = horizon)
}

# Returns either `profile`, the debt maturing each year as a share of GDP, or
# `share`, the part of the debt that matures. A length-one profile is an average
# maturity in years, except that a one-year horizon makes it ambiguous: a one-year
# profile also has length one.
resolve_maturity <- function(x, debt, horizon, call = rlang::caller_env()) {
  if (any(x < 0)) cli_abort("{.arg maturity_profile} must not be negative.", call = call)
  if (length(x) > 1) {
    return(list(profile = recycle_input(x, horizon, "maturity_profile")))
  }

  if (horizon == 1 && x >= 0 && x < 1 && x <= debt) {
    # As an average maturity this would have more debt maturing than exists
    cli_inform(c(
      "i" = "With {.code horizon = 1}, {.code maturity_profile = {x}} is read as the share of GDP maturing.",
      " " = "Use {.arg share_due} for a share of the debt."
    ))
    return(list(profile = x))
  }
  if (x <= 0) {
    cli_abort("{.arg maturity_profile} must be positive when scalar.")
  }
  if (horizon == 1 && (x < 1 || x <= debt)) {
    cli_abort(c(
      "With {.code horizon = 1}, {.code maturity_profile = {x}} could be a share of GDP or an average maturity in years.",
      "i" = "Use {.arg share_due} instead. For a share of GDP {.code m}, that is about {.code m / debt}."
    ))
  }
  if (x < 1) {
    cli_abort("An average maturity of {x} years has more debt falling due each year than there is. Use {.arg share_due}.")
  }
  cli_warn(c(
    "An average maturity is a poor guide to how much debt falls due each year.",
    "i" = "{x} years is read as {fmt_pct(1 / x)} of the debt a year. It can be half that, or twice as much if there are many short bills.",
    "i" = "Give {.arg share_due}, the share of the debt that falls due within a year, if you can find it."
  ))
  list(share = rep(1 / x, horizon))
}

#' @export
print.dk_gfn <- function(x, ...) {
  cli::cli_h3("Gross Financing Needs (% of GDP)")
  cli::cli_text("")

  hdr <- sprintf("  %-6s %10s %10s %10s %10s",
                 "Year", "Deficit", "Interest", "Maturing", "GFN")
  cat(hdr, "\n")
  cat(paste(rep("-", nchar(hdr)), collapse = ""), "\n")


  for (i in seq_len(nrow(x))) {
    cat(sprintf("  %-6d %9.1f%% %9.1f%% %9.1f%% %9.1f%%\n",
                x$year[i],
                x$primary_deficit[i] * 100,
                x$interest_payments[i] * 100,
                x$maturing_debt[i] * 100,
                x$gfn[i] * 100))
  }
  invisible(x)
}

#' @export
plot.dk_gfn <- function(x, main = "Gross Financing Needs", ...) {
  parts <- rbind(x$primary_deficit, x$interest_payments, x$maturing_debt) * 100
  cols <- c("#003078", "#5694CA", "#D4351C")

  # barplot() draws a negative part over the positive ones, so stack a primary
  # surplus below zero and the rest above it
  pos <- pmax(parts, 0)
  neg <- pmin(parts, 0)
  ylim <- c(min(colSums(neg)), max(colSums(pos))) * 1.3

  mids <- do.call(barplot, utils::modifyList(list(
    pos,
    beside = FALSE,
    names.arg = x$year,
    col = cols,
    ylim = ylim,
    ylab = "% of GDP",
    xlab = "Year",
    main = main,
    border = NA
  ), list(...)))
  if (any(neg < 0)) {
    barplot(neg, beside = FALSE, col = cols, border = NA, add = TRUE, axes = FALSE)
    abline(h = 0)
    # The bars no longer add up to the total by eye, so mark it
    points(mids, x$gfn * 100, pch = 18, cex = 1.2)
  }
  # One row, so that it fits above the bars
  legend("top", horiz = TRUE,
         legend = c("Primary deficit", "Interest", "Maturing debt",
                    if (any(neg < 0)) "GFN"),
         fill = c(cols, if (any(neg < 0)) NA),
         pch = c(NA, NA, NA, if (any(neg < 0)) 18),
         border = NA, bty = "n", cex = 0.8)
  invisible(x)
}
