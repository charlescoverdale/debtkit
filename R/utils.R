# Input validation helpers

validate_numeric_vector <- function(x, name, min_length = 1) {
  if (!is.numeric(x)) {
    cli_abort("{.arg {name}} must be numeric.")
  }
  if (any(is.na(x))) {
    cli_abort("{.arg {name}} must not contain NA values.")
  }
  if (length(x) < min_length) {
    cli_abort("{.arg {name}} must have at least {min_length} element{?s}.")
  }
}

validate_ratio <- function(x, name) {
  validate_numeric_vector(x, name)
}

validate_positive_scalar <- function(x, name) {
  if (!is.numeric(x) || length(x) != 1 || is.na(x) || x <= 0) {
    cli_abort("{.arg {name}} must be a single positive number.")
  }
}

validate_scalar <- function(x, name) {
  if (!is.numeric(x) || length(x) != 1 || is.na(x)) {
    cli_abort("{.arg {name}} must be a single number.")
  }
}

validate_positive_integer <- function(x, name) {
  if (!is.numeric(x) || length(x) != 1 || is.na(x) || x < 1 ||
      x != round(x) || x > .Machine$integer.max) {
    cli_abort("{.arg {name}} must be a single positive integer.")
  }
}

# Recycle a scalar or vector to match a target length
recycle_input <- function(x, n, name) {
  if (length(x) == 1) {
    return(rep(x, n))
  }
  if (length(x) != n) {
    cli_abort("{.arg {name}} must be length 1 or {n}, not {length(x)}.")
  }
  x
}

# Order that puts observations labelled by `years` oldest first. Both callers
# compare each row with the one before, so a missing year would be read as a
# one-year change.
order_years <- function(years) {
  validate_numeric_vector(years, "years")
  if (anyDuplicated(years) > 0) {
    cli_abort("{.arg years} must not contain duplicates.")
  }
  o <- order(years)
  step <- diff(years[o])
  if (length(step) && any(abs(step - min(step)) > 1e-8)) {
    gap <- which(step - min(step) > 1e-8)[1]
    cli_abort(c(
      "{.arg years} must be evenly spaced.",
      "x" = "There is a gap between {years[o][gap]} and {years[o][gap + 1]}.",
      "i" = "Analyse the years on each side of it separately."
    ))
  }
  # Data every second or fifth year would pass for yearly data
  if (length(step) && step[1] > 1 + 1e-8) {
    cli_warn(c(
      "{.arg years} are {step[1]} years apart, and each step is read as one year.",
      "i" = "Use yearly data, or give interest, growth and balances for the whole step."
    ))
  }
  o
}

validate_growth <- function(x) {
  validate_numeric_vector(x, "gdp_growth")
  if (any(x <= -1)) {
    cli_abort("{.arg gdp_growth} must be greater than -1 (100% contraction).")
  }
}

# Everything is a decimal. Typing 4 for 4% gives a debt path that looks like an
# answer. Inflation can carry growth past 100% a year, so this only warns. In a
# currency crisis the price of foreign currency can double or triple.
warn_if_percent <- function(...) {
  x <- list(...)
  limit <- c(debt = 10, exchange_shock = 3)[names(x)]
  limit[is.na(limit)] <- 1
  big <- names(x)[mapply(function(v, l) any(abs(v) >= l), x, limit)]
  if (length(big)) {
    cli_warn(c(
      "{.arg {big}} {?looks/look} like {?a percentage/percentages}.",
      "i" = "Enter decimals: {.code 0.04} for 4%, {.code 0.90} for 90% of GDP."
    ))
  }
}

# Corner of a line chart that starts at zero where a legend hides least
legend_corner <- function(y, y_lim, side) {
  paste0(if (min(y) > mean(y_lim)) "bottom" else "top", side)
}

# Format a ratio as percentage string
fmt_pct <- function(x, digits = 1) {
  paste0(round(x * 100, digits), "%")
}

# Format a ratio as percentage points string
fmt_pp <- function(x, digits = 1) {
 paste0(round(x * 100, digits), " pp")
}
