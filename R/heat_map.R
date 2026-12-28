#' IMF-Style Risk Heat Map
#'
#' Classifies sovereign debt risk as low, medium, or high from debt-to-GDP, gross
#' financing needs, and optional debt-profile indicators, using thresholds in the
#' IMF's 2013 guidance note. Advanced economies and emerging markets use
#' different thresholds. A value is low below the first threshold, high above the
#' second and medium in between.
#'
#' For debt and gross financing needs, in per cent of GDP, the first threshold is
#' the level above which the note asks for a deeper analysis (paragraph 7) and the
#' second is its debt burden benchmark (Table 7):
#'
#' \tabular{lll}{
#'   Indicator \tab Advanced economies \tab Emerging markets \cr
#'   Debt \tab 60 and 85 \tab 50 and 70 \cr
#'   Gross financing needs \tab 15 and 20 \tab 10 and 15
#' }
#'
#' The debt-profile benchmarks are the lower and upper early warning benchmarks
#' in Tables 5a and 5b of the guidance note, in per cent of total debt:
#'
#' \tabular{lll}{
#'   Indicator \tab Advanced economies \tab Emerging markets \cr
#'   `nonresident_share` \tab 30 and 45 \tab 15 and 45 \cr
#'   `fx_share` \tab none \tab 20 and 60 \cr
#'   `change_st_debt` \tab 1 and 1.5 \tab 0.5 and 1
#' }
#'
#' The IMF sets no foreign-currency benchmark for advanced economies, so
#' `fx_share` is reported but not rated for them. It also has none for
#' `share_st_debt` or `bank_share`: those thresholds (10 and 15 per cent, and 15
#' and 25 per cent) are this package's own.
#'
#' The IMF's heat map is built differently. It rates debt and financing needs by
#' whether they pass the benchmark in the baseline (high) or only in a stress test
#' (medium), and it gives no overall rating. The overall rating here is this
#' package's own.
#'
#' The IMF replaced this framework in 2022 with the Sovereign Risk and Debt
#' Sustainability Framework, which works differently and is not implemented here.
#'
#' @param debt Numeric scalar. Debt-to-GDP ratio.
#' @param gross_financing_needs Numeric scalar. Gross financing needs as a share
#'   of GDP.
#' @param debt_profile Optional named list of debt-profile indicators (all as
#'   ratios):
#'   \describe{
#'     \item{share_st_debt}{Share of short-term debt in total debt.}
#'     \item{fx_share}{Share of foreign-currency-denominated debt.}
#'     \item{nonresident_share}{Share of debt held by non-residents.}
#'     \item{bank_share}{Share of debt held by domestic banks.}
#'     \item{change_st_debt}{Year-on-year change in the share of short-term
#'       debt in total debt (`0.01` for a rise of 1 percentage point).}
#'   }
#' @param country_type Character. Either `"ae"` (advanced economy, default) or
#'   `"em"` (emerging market).
#'
#' @return An S3 object of class `dk_heatmap` containing:
#' \describe{
#'   \item{ratings}{Named list of risk ratings (`"low"`, `"medium"`, or
#'     `"high"`) for each indicator, `NA` where there is no benchmark.}
#'   \item{overall}{Character. Overall risk level: `"high"` if any indicator is
#'     high, `"medium"` if any is medium, otherwise `"low"`.}
#'   \item{values}{Named list of input values.}
#'   \item{thresholds}{The thresholds used for classification.}
#'   \item{country_type}{The country type used.}
#' }
#'
#' @references
#' International Monetary Fund (2013). *Staff Guidance Note for Public Debt
#' Sustainability Analysis in Market-Access Countries*. IMF Policy Paper.
#' \doi{10.5089/9781498341844.007}
#'
#' International Monetary Fund (2022). *Staff Guidance Note on the Sovereign
#' Risk and Debt Sustainability Framework for Market Access Countries*.
#' IMF Policy Paper. \doi{10.5089/9798400216862.007}
#'
#' @export
#' @examples
#' hm <- dk_heat_map(
#'   debt = 0.90,
#'   gross_financing_needs = 0.18,
#'   debt_profile = list(nonresident_share = 0.35, share_st_debt = 0.12),
#'   country_type = "ae"
#' )
#' hm
dk_heat_map <- function(debt,
                        gross_financing_needs,
                        debt_profile = NULL,
                        country_type = c("ae", "em")) {

  # -- Validate inputs --------------------------------------------------------
  validate_scalar(debt, "debt")
  validate_scalar(gross_financing_needs, "gross_financing_needs")
  country_type <- match.arg(country_type)

  if (!is.null(debt_profile)) {
    if (!is.list(debt_profile) || length(names(debt_profile)) != length(debt_profile)) {
      cli_abort("{.arg debt_profile} must be a named list or {.val NULL}.")
    }
    valid_names <- c("share_st_debt", "fx_share", "nonresident_share",
                     "bank_share", "change_st_debt")
    unknown <- setdiff(names(debt_profile), valid_names)
    if (length(unknown) > 0) {
      cli_warn("Unknown {.arg debt_profile} element{?s}: {.val {unknown}}.")
    }
    for (nm in names(debt_profile)) {
      validate_scalar(debt_profile[[nm]], paste0("debt_profile$", nm))
    }
  }
  do.call(warn_if_percent, c(
    list(debt = debt, gross_financing_needs = gross_financing_needs),
    debt_profile[intersect(names(debt_profile), c("share_st_debt", "fx_share",
                                                 "nonresident_share", "bank_share",
                                                 "change_st_debt"))]
  ))

  # -- Define thresholds ------------------------------------------------------
  if (country_type == "ae") {
    thresholds <- list(
      debt = c(medium = 0.60, high = 0.85),
      gfn  = c(medium = 0.15, high = 0.20),
      # IMF (2013), Table 5b; no foreign-currency benchmark for AEs
      fx_share         = c(medium = NA_real_, high = NA_real_),
      nonresident_share = c(medium = 0.30, high = 0.45),
      change_st_debt   = c(medium = 0.01, high = 0.015),
      # This package's own: the IMF has no benchmark
      share_st_debt    = c(medium = 0.10, high = 0.15),
      bank_share       = c(medium = 0.15, high = 0.25)
    )
  } else {
    thresholds <- list(
      debt = c(medium = 0.50, high = 0.70),
      gfn  = c(medium = 0.10, high = 0.15),
      # IMF (2013), Table 5a
      fx_share         = c(medium = 0.20, high = 0.60),
      nonresident_share = c(medium = 0.15, high = 0.45),
      change_st_debt   = c(medium = 0.005, high = 0.01),
      # This package's own: the IMF has no benchmark
      share_st_debt    = c(medium = 0.10, high = 0.15),
      bank_share       = c(medium = 0.15, high = 0.25)
    )
  }

  # -- Classification helper --------------------------------------------------
  classify <- function(value, thresh) {
    if (anyNA(thresh)) return(NA_character_)
    if (value > thresh["high"]) return("high")
    if (value >= thresh["medium"]) return("medium")
    "low"
  }

  # -- Rate each indicator ----------------------------------------------------
  ratings <- list()
  values  <- list()

  ratings$debt <- classify(debt, thresholds$debt)
  values$debt  <- debt

  ratings$gross_financing_needs <- classify(gross_financing_needs,
                                            thresholds$gfn)
  values$gross_financing_needs  <- gross_financing_needs

  if (!is.null(debt_profile)) {
    profile_indicators <- c("share_st_debt", "fx_share", "nonresident_share",
                            "bank_share", "change_st_debt")
    for (nm in profile_indicators) {
      if (!is.null(debt_profile[[nm]])) {
        ratings[[nm]] <- classify(debt_profile[[nm]], thresholds[[nm]])
        values[[nm]]  <- debt_profile[[nm]]
      }
    }
  }

  # -- Overall risk -----------------------------------------------------------
  all_ratings <- stats::na.omit(unlist(ratings))
  if (any(all_ratings == "high")) {
    overall <- "high"
  } else if (any(all_ratings == "medium")) {
    overall <- "medium"
  } else {
    overall <- "low"
  }

  structure(
    list(
      ratings      = ratings,
      overall      = overall,
      values       = values,
      thresholds   = thresholds,
      country_type = country_type
    ),
    class = "dk_heatmap"
  )
}


# -- print method -------------------------------------------------------------

#' @export
print.dk_heatmap <- function(x, ...) {
  type_label <- if (x$country_type == "ae") "Advanced Economy" else
    "Emerging Market"

  cli_h1("IMF-Style Risk Heat Map ({type_label})")

  # Colour-coded risk labels
  colour_rating <- function(rating) {
    switch(rating,
      low    = cli::col_green("LOW"),
      medium = cli::col_yellow("MEDIUM"),
      high   = cli::col_red("HIGH"),
      "not rated (no IMF benchmark)"
    )
  }

  # Pretty indicator names
  pretty_name <- function(nm) {
    switch(nm,
      debt                 = "Debt / GDP",
      gross_financing_needs = "Gross financing needs / GDP",
      share_st_debt        = "Short-term debt share",
      fx_share             = "Foreign currency share",
      nonresident_share    = "Non-resident share",
      bank_share           = "Domestic bank share",
      change_st_debt       = "Change in ST debt share",
      nm
    )
  }

  cat("\n")
  for (nm in names(x$ratings)) {
    label <- pretty_name(nm)
    val   <- fmt_pct(x$values[[nm]])
    rating <- colour_rating(x$ratings[[nm]])
    cat(sprintf("  %-30s %8s    %s\n", label, val, rating))
  }

  cat("\n")
  cli_rule()
  overall_col <- colour_rating(x$overall)
  cat(sprintf("  Overall risk:                             %s\n", overall_col))

  invisible(x)
}
