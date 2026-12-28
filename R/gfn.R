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
#' Without `gdp_growth`, GDP is assumed not to grow (\eqn{g = 0}). If GDP does
#' grow, that overstates interest, and by more each year, so a message says so.
#'
#' @param debt Numeric scalar. Initial debt-to-GDP ratio.
#' @param interest_rate Numeric scalar or vector of length `horizon`. Effective
#'   nominal interest rate on government debt.
#' @param maturity_profile Numeric vector or scalar. If a vector, gives the
#'   share of GDP maturing in each year of the horizon. If a scalar, interpreted
#'   as the average maturity in years; debt is assumed to mature uniformly at
#'   `debt / maturity_profile` per year. With `horizon = 1` a single value could
#'   mean either. A value below 1 and no larger than `debt` is then read as the
#'   share of GDP maturing, with a message; a value of 1 or more and larger than
#'   `debt` as an average maturity; anything else is an error. Use
#'   `average_maturity` to avoid the question.
#' @param primary_balance Numeric scalar or vector of length `horizon`. Primary
#'   balance as a share of GDP (positive = surplus).
#' @param horizon Integer scalar. Projection horizon in years. Default `5`.
#' @param gdp_growth Numeric scalar or vector of length `horizon`. Nominal GDP
#'   growth rate. If `NULL` (default), GDP is assumed not to grow.
#' @param average_maturity Numeric scalar. Average maturity of the debt in years,
#'   given instead of `maturity_profile`.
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
#' # Scalar average maturity of 7 years
#' dk_gfn(debt = 0.90, interest_rate = 0.03,
#'        maturity_profile = 7, primary_balance = -0.02,
#'        gdp_growth = 0.04)
#'
#' # Explicit maturity profile
#' dk_gfn(debt = 0.90, interest_rate = 0.03,
#'        maturity_profile = c(0.15, 0.12, 0.10, 0.08, 0.05),
#'        primary_balance = -0.02, gdp_growth = 0.04)
dk_gfn <- function(debt,
                   interest_rate,
                   maturity_profile,
                   primary_balance,
                   horizon = 5,
                   gdp_growth = NULL,
                   average_maturity = NULL) {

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
  if (no_profile == is.null(average_maturity)) {
    cli_abort("Give one of {.arg maturity_profile} and {.arg average_maturity}.")
  }
  if (no_profile) {
    validate_positive_scalar(average_maturity, "average_maturity")
    mat <- rep(debt / average_maturity, horizon)
  } else {
    validate_numeric_vector(maturity_profile, "maturity_profile")
    mat <- resolve_maturity(maturity_profile, debt, horizon)
  }

  # -- Compute GFN for each year ----------------------------------------------
  # Debt rolls forward as in dk_project(); maturing debt is refinanced, so it
  # does not change the stock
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
    maturing_debt[t]     <- mat[t]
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

# A length-one profile is an average maturity in years, except that a one-year
# horizon makes it ambiguous: a one-year profile also has length one.
resolve_maturity <- function(x, debt, horizon) {
  if (length(x) > 1) return(recycle_input(x, horizon, "maturity_profile"))

  if (horizon == 1 && x >= 0 && x < 1 && x <= debt) {
    # As an average maturity this would have more debt maturing than exists
    cli_inform(c(
      "i" = "With {.code horizon = 1}, {.code maturity_profile = {x}} is read as the share of GDP maturing.",
      " " = "Use {.arg average_maturity} for an average maturity in years."
    ))
    return(x)
  }
  if (x <= 0) {
    cli_abort("{.arg maturity_profile} must be positive when scalar.")
  }
  if (horizon == 1 && (x < 1 || x <= debt)) {
    cli_abort(c(
      "With {.code horizon = 1}, {.code maturity_profile = {x}} could be a share of GDP or an average maturity in years.",
      "i" = "Use {.arg average_maturity} instead. For a share of GDP {.code m}, that is {.code debt / m}."
    ))
  }
  rep(debt / x, horizon)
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
