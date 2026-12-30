#' S1 and S2 Sustainability Gap Indicators
#'
#' Computes the S1 and S2 fiscal sustainability gap indicators used by the
#' European Commission to assess the size of the permanent budgetary adjustment
#' required to ensure debt sustainability.
#'
#' **S1** measures the permanent adjustment in the structural primary balance
#' needed to bring the debt-to-GDP ratio to `target_debt` in `target_year`
#' years, taking into account projected increases in age-related expenditure.
#' The adjustment is made in full in the first year, as in the Commission's Debt
#' Sustainability Monitor 2025. That report aims for 60 per cent of GDP in 2070,
#' and the 2012 one aimed for 2030 with an adjustment phased in up to 2020. The
#' default here is 20 years. When debt is above the target, a nearer date makes S1
#' larger, and its rating stricter, than the Commission's own.
#'
#' **S2** measures the permanent adjustment needed to stabilise the debt-to-GDP
#' ratio over an infinite horizon, including the cost of future increases in
#' age-related spending. It is defined only if the interest rate is above growth:
#' otherwise debt can be rolled over for ever and the infinite sum behind it does
#' not converge (Annex 8.1 of the 2012 report). You get the balance that stabilises
#' debt all the same, with a warning.
#'
#' **Ageing costs** enter both indicators as the average increase in spending
#' over the period, weighted by the accumulated interest-growth factor
#' (equations 4 and 8 in Annex 8.1 of the 2012 report). Both assume that
#' spending rises by `ageing_costs` at once and stays there, so the average is
#' `ageing_costs` itself. If the increase builds up in a straight line over
#' `target_year` years, use about half of it for S1. S2 looks at all future years, so
#' there use the average with later years counted for less: `0.9` of the full increase if
#' it takes 20 years to build up and the interest rate is a point above growth.
#'
#' **Risk ratings** use the Commission's current thresholds, which are the same for
#' both: low below 2, medium from 2 to 6 and high above 6 percentage points of GDP
#' (Debt Sustainability Monitor 2025, pages 58 and 63 and Annex A6). The 2012 report
#' had 0 and 3 for S1, made for the phased adjustment.
#'
#' @param debt Numeric scalar. Current debt-to-GDP ratio.
#' @param structural_balance Numeric scalar. Current structural primary
#'   balance as a share of GDP (positive = surplus).
#' @param gdp_growth Numeric scalar. GDP growth rate, real or nominal.
#' @param interest_rate Numeric scalar. Interest rate on government debt: real if
#'   `gdp_growth` is real, nominal if it is nominal. Real rates give the same
#'   answer as nominal ones with the same inflation in both.
#' @param ageing_costs Numeric scalar. Projected increase in age-related
#'   expenditure as percentage points of GDP. Default `0`.
#' @param target_debt Numeric scalar. Target debt-to-GDP ratio for S1.
#'   Default `0.60`.
#' @param target_year Integer scalar. Number of years to reach the target
#'   debt ratio. Default `20`.
#' @param indicator Character. Which indicator to compute: `"S1"`, `"S2"`, or
#'   `"both"` (default).
#'
#' @return An S3 object of class `dk_sgap` containing:
#' \describe{
#'   \item{S1}{The S1 sustainability gap (or `NA` if not requested).}
#'   \item{S2}{The S2 sustainability gap (or `NA` if not requested).}
#'   \item{risk_S1}{Risk classification for S1: `"low"`, `"medium"`, or
#'     `"high"`.}
#'   \item{risk_S2}{Risk classification for S2: `"low"`, `"medium"`, or
#'     `"high"`.}
#'   \item{required_pb}{The structural primary balance needed to reach the
#'     target, after paying for ageing costs.}
#'   \item{current_pb}{The current structural primary balance.}
#'   \item{inputs}{A list storing all input parameters.}
#' }
#'
#' @references
#' European Commission (2012). *Fiscal Sustainability Report 2012*. European
#' Economy 8/2012, Directorate-General for Economic and Financial Affairs.
#' <https://ec.europa.eu/economy_finance/publications/european_economy/2012/fiscal-sustainability-report_en.htm>
#'
#' European Commission (2026). *Debt Sustainability Monitor 2025*. European Economy
#' Institutional Paper 332.
#' <https://economy-finance.ec.europa.eu/publications/debt-sustainability-monitor-2025_en>
#'
#' @export
#' @examples
#' dk_sustainability_gap(
#'   debt = 0.90,
#'   structural_balance = -0.01,
#'   gdp_growth = 0.015,
#'   interest_rate = 0.025,
#'   ageing_costs = 0.02
#' )
dk_sustainability_gap <- function(debt,
                                  structural_balance,
                                  gdp_growth,
                                  interest_rate,
                                  ageing_costs = 0,
                                  target_debt = 0.60,
                                  target_year = 20,
                                  indicator = c("both", "S1", "S2")) {

  # -- Validate inputs --------------------------------------------------------
  validate_scalar(debt, "debt")
  validate_scalar(structural_balance, "structural_balance")
  validate_scalar(gdp_growth, "gdp_growth")
  validate_scalar(interest_rate, "interest_rate")
  validate_scalar(ageing_costs, "ageing_costs")
  validate_scalar(target_debt, "target_debt")
  validate_positive_integer(target_year, "target_year")
  validate_growth(gdp_growth)
  warn_if_percent(debt = debt, structural_balance = structural_balance,
                  gdp_growth = gdp_growth, interest_rate = interest_rate,
                  ageing_costs = ageing_costs, target_debt = target_debt)

  indicator <- match.arg(indicator)
  if (indicator != "S1" && interest_rate <= gdp_growth) {
    cli_warn(c(
      "S2 assumes an interest rate above GDP growth, and here it is not.",
      "i" = "The value returned is the adjustment that keeps debt at its current ratio."
    ))
  }

  # -- Interest-growth differential -------------------------------------------
  r <- interest_rate
  g <- gdp_growth
  ig_diff <- (r - g) / (1 + g)

  # -- Risk classification helper ---------------------------------------------
  # The same for S1 and S2 in the Debt Sustainability Monitor 2025, Annex A6
  classify_gap <- function(gap) {
    if (is.na(gap)) return(NA_character_)
    if (gap < 0.02) return("low")
    if (gap <= 0.06) return("medium")
    "high"
  }

  # -- S1 indicator -----------------------------------------------------------
  S1 <- NA_real_
  required_pb <- NA_real_
  risk_S1 <- NA_character_

  if (indicator %in% c("both", "S1")) {
    # Required average primary balance to reduce debt from current to target
    # over target_year periods, using the debt dynamics recurrence:
    #
    # d(T) = [(1+r)/(1+g)]^T * d(0) - pb * sum_{t=0}^{T-1} [(1+r)/(1+g)]^t
    #
    # Solving for pb:
    # pb = {[(1+r)/(1+g)]^T * d(0) - d(T)} / sum_{t=0}^{T-1} [(1+r)/(1+g)]^t

    snowball <- (1 + r) / (1 + g)

    if (abs(snowball - 1) < 1e-10) {
      # When r == g, the sum simplifies
      geometric_sum <- target_year
    } else {
      geometric_sum <- (snowball^target_year - 1) / (snowball - 1)
    }

    required_pb <- (snowball^target_year * debt - target_debt) / geometric_sum

    # A weighted average of costs over the period, all equal to ageing_costs
    # for the step increase that S2 assumes too
    S1 <- required_pb - structural_balance + ageing_costs
    risk_S1 <- classify_gap(S1)
  }

  # -- S2 indicator -----------------------------------------------------------
  S2 <- NA_real_
  risk_S2 <- NA_character_

  if (indicator %in% c("both", "S2")) {
    # S2 = (r-g)/(1+g) * d - structural_balance + ageing costs
    #
    # S2 is a flow: the permanent change in the primary balance, per year.
    # The ageing term is therefore the annuity value of the present value
    # of future ageing costs, not the present value itself. For a
    # permanent step increase of `ageing_costs` the present value is
    # ageing_costs * (1 + g) / (r - g), and its annuity at the same rate,
    # (r - g) / (1 + g) times that, is `ageing_costs` again, whatever the
    # sign of r - g.

    debt_stabilising_pb <- ig_diff * debt
    S2 <- debt_stabilising_pb - structural_balance + ageing_costs

    risk_S2 <- classify_gap(S2)
  }

  structure(
    list(
      S1          = S1,
      S2          = S2,
      risk_S1     = risk_S1,
      risk_S2     = risk_S2,
      required_pb = required_pb,
      current_pb  = structural_balance,
      inputs      = list(
        debt               = debt,
        structural_balance = structural_balance,
        gdp_growth         = gdp_growth,
        interest_rate      = interest_rate,
        ageing_costs       = ageing_costs,
        target_debt        = target_debt,
        target_year        = target_year,
        indicator          = indicator
      )
    ),
    class = "dk_sgap"
  )
}


# -- print method -------------------------------------------------------------

#' @export
print.dk_sgap <- function(x, ...) {
  cli_h1("Sustainability Gap Indicators")

  cli_bullets(c(
    "*" = "Current debt/GDP: {fmt_pct(x$inputs$debt)}",
    "*" = "Current structural PB: {fmt_pct(x$current_pb)}",
    "*" = "Interest rate: {fmt_pct(x$inputs$interest_rate)}",
    "*" = "GDP growth: {fmt_pct(x$inputs$gdp_growth)}"
  ))

  colour_risk <- function(risk) {
    switch(risk,
      low    = cli::col_green(toupper(risk)),
      medium = cli::col_yellow(toupper(risk)),
      high   = cli::col_red(toupper(risk)),
      risk
    )
  }

  if (!is.na(x$S1)) {
    cat("\n")
    cli_h2("S1 Indicator")
    cli_bullets(c(
      "*" = "Required PB adjustment: {fmt_pp(x$S1)}",
      "*" = "Required structural PB: {fmt_pct(x$required_pb)}",
      "*" = "Target debt/GDP: {fmt_pct(x$inputs$target_debt)} in {x$inputs$target_year} years"
    ))
    cat(sprintf("  Risk: %s\n", colour_risk(x$risk_S1)))
  }

  if (!is.na(x$S2)) {
    cat("\n")
    cli_h2("S2 Indicator")
    cli_bullets(c(
      "*" = "Required PB adjustment: {fmt_pp(x$S2)}",
      "*" = "Ageing costs: {fmt_pp(x$inputs$ageing_costs)}"
    ))
    cat(sprintf("  Risk: %s\n", colour_risk(x$risk_S2)))
  }

  invisible(x)
}
