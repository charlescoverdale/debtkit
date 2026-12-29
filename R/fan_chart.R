#' Stochastic Debt Fan Chart
#'
#' Projects debt-to-GDP paths via Monte Carlo simulation using the standard
#' debt dynamics equation. In each year, correlated shocks to growth, the
#' interest rate, and the primary balance are drawn and added to the baseline
#' paths. The result is a fan chart showing the distribution of projected debt
#' paths.
#'
#' @section Persistence of shocks:
#' With shocks from [dk_estimate_shocks()] by `method = "var"` or
#' `"bootstrap"`, shocks persist as the estimated VAR(1) says they do: the
#' deviation from the baseline in year t is
#' \deqn{u_t = A u_{t-1} + e_t, \quad u_0 = 0}{u(t) = A u(t-1) + e(t), u(0) = 0}
#' where `A` is `var_coefficients` and `e` is a new draw, from a multivariate
#' normal distribution or, for `"bootstrap"`, from the residuals, scaled to have
#' that same covariance matrix. This follows
#' Celasun, Debrun and Ostry (2006), who draw from the residual covariance
#' matrix and let the VAR generate the paths. They differ in centring the paths
#' on the VAR's own forecast, not on a baseline you supply, and in taking the
#' primary balance from an estimated fiscal reaction function.
#'
#' With `method = "normal"` or `shock_vcov`, the draws are independent from
#' one year to the next and shocks do not persist.
#'
#' @section What the bands leave out:
#' The simulations take the estimated size, correlation and persistence of the
#' shocks as exact. They were measured from a few decades of data at most, so the
#' true range is wider than the bands, most of all with few years of data or shocks
#' that die out slowly. The bands also describe shocks like those of the past, not
#' the chance of a change in policy.
#'
#' @param debt Numeric scalar; initial debt-to-GDP ratio.
#' @param interest_rate Numeric scalar or vector of length `horizon`;
#'   baseline interest rate path.
#' @param gdp_growth Numeric scalar or vector of length `horizon`;
#'   baseline GDP growth path.
#' @param primary_balance Numeric scalar or vector of length `horizon`;
#'   baseline primary balance-to-GDP path.
#' @param shocks A `dk_shocks` object (from [dk_estimate_shocks()]) providing
#'   the shock distribution. With neither `shocks` nor `shock_vcov` every path is
#'   the baseline, and a warning says so.
#' @param shock_vcov Optional 3x3 variance-covariance matrix (alternative to
#'   `shocks`). Rows/columns ordered: growth, interest_rate, primary_balance.
#'   A zero variance switches a shock off. Ignored if `shocks` is provided.
#' @param n_sim Integer; number of Monte Carlo simulations (default 1000).
#' @param horizon Integer; projection horizon in years (default 5).
#' @param confidence Numeric vector of quantile levels for fan bands
#'   (default `c(0.10, 0.25, 0.50, 0.75, 0.90)`).
#' @param seed Optional integer seed for reproducibility.
#'
#' @section Random number generation:
#' Passing `seed` calls [set.seed()] and does not restore the previous state,
#' so the caller's random stream is left reseeded after the call. This is
#' deliberate: a save-and-restore implementation was removed at CRAN's request
#' in 0.1.2 because it manipulated `.GlobalEnv`. If you need to continue a
#' reproducible stream afterwards, call [set.seed()] again yourself, or omit
#' `seed` and seed the surrounding script instead.

#' @return An S3 object of class `dk_fan` with components:
#' \describe{
#'   \item{simulations}{Matrix of dimension `n_sim` x (`horizon` + 1)
#'     containing all simulated debt paths.}
#'   \item{quantiles}{Matrix of quantiles at each time step, with rows
#'     corresponding to the `confidence` levels.}
#'   \item{baseline}{Numeric vector of length `horizon` + 1; the
#'     deterministic baseline debt path.}
#'   \item{confidence}{The quantile levels used.}
#'   \item{horizon}{The projection horizon.}
#'   \item{prob_above}{Named list with the probability of debt exceeding
#'     60 percent, 90 percent, and 120 percent of GDP at the terminal year.}
#' }
#'
#' @references
#' Celasun, O., Debrun, X. and Ostry, J.D. (2006). "Primary Surplus Behavior
#'   and Risks to Fiscal Sustainability in Emerging Market Countries: A
#'   'Fan-Chart' Approach." \emph{IMF Staff Papers}, 53(3), 401--425.
#'   \doi{10.2307/30035919}
#'
#' @examples
#' set.seed(1)
#' n <- 30
#' g <- rnorm(n, 0.02, 0.015)
#' r <- rnorm(n, 0.03, 0.01)
#' pb <- rnorm(n, -0.02, 0.01)
#' shocks <- dk_estimate_shocks(g, r, pb)
#'
#' fan <- dk_fan_chart(
#'   debt = 0.90,
#'   interest_rate = 0.03,
#'   gdp_growth = 0.02,
#'   primary_balance = -0.02,
#'   shocks = shocks,
#'   n_sim = 500,
#'   horizon = 10,
#'   seed = 42
#' )
#' print(fan)
#'
#' @export
dk_fan_chart <- function(debt,
                         interest_rate,
                         gdp_growth,
                         primary_balance,
                         shocks = NULL,
                         shock_vcov = NULL,
                         n_sim = 1000L,
                         horizon = 5L,
                         confidence = c(0.10, 0.25, 0.50, 0.75, 0.90),
                         seed = NULL) {

  # ---- Validation ----
  validate_scalar(debt, "debt")
  validate_positive_integer(n_sim, "n_sim")
  validate_positive_integer(horizon, "horizon")

  validate_numeric_vector(interest_rate, "interest_rate")
  validate_growth(gdp_growth)
  validate_numeric_vector(primary_balance, "primary_balance")
  warn_if_percent(debt = debt, interest_rate = interest_rate,
                  gdp_growth = gdp_growth, primary_balance = primary_balance)

  r_path  <- recycle_input(interest_rate, horizon, "interest_rate")
  g_path  <- recycle_input(gdp_growth, horizon, "gdp_growth")
  pb_path <- recycle_input(primary_balance, horizon, "primary_balance")

  validate_numeric_vector(confidence, "confidence")
  if (any(confidence <= 0 | confidence >= 1)) {
    cli_abort("{.arg confidence} values must be between 0 and 1 (exclusive).")
  }
  confidence <- sort(unique(confidence))

  # ---- Resolve shock vcov ----
  var_coef   <- NULL
  has_shocks <- !is.null(shocks)
  has_vcov   <- !is.null(shock_vcov)

  if (has_shocks) {
    if (!inherits(shocks, "dk_shocks")) {
      cli_abort("{.arg shocks} must be a {.cls dk_shocks} object.")
    }
    vcov_mat <- shocks$vcov
    var_coef <- shocks$var_coefficients
    if (!is.null(var_coef)) {
      root <- max(Mod(eigen(var_coef, only.values = TRUE)$values))
      if (root >= 1) {
        cli_warn(c(
          "The estimated VAR is not stationary (largest root {round(root, 2)}), so shocks grow over time.",
          "i" = "The bands widen without limit. A longer history or {.code method = \"normal\"} may be more sensible."
        ))
      }
    }
  } else if (has_vcov) {
    if (!is.matrix(shock_vcov) || !all(dim(shock_vcov) == c(3, 3))) {
      cli_abort("{.arg shock_vcov} must be a 3x3 matrix.")
    }
    vcov_mat <- shock_vcov
  } else {
    vcov_mat <- NULL
    cli_warn(c(
      "No shocks given, so every simulated path is the baseline.",
      "i" = "Use {.code shocks = dk_estimate_shocks(...)} or {.arg shock_vcov}."
    ))
  }

  # ---- Set seed ----
  if (!is.null(seed)) {
    set.seed(seed)
  }

  # ---- Generate shocks ----
  use_bootstrap <- has_shocks && isTRUE(shocks$bootstrap) &&
    !is.null(shocks$residuals)

  if (use_bootstrap) {
    # Bootstrap: resample rows of the residual matrix with replacement
    n_resid <- nrow(shocks$residuals)
    idx <- sample.int(n_resid, size = n_sim * horizon, replace = TRUE)
    # Each equation has an intercept and a slope per series, which makes the
    # residuals smaller than the shocks behind them by this factor
    k <- ncol(var_coef) + 1
    scale <- if (n_resid > k) sqrt(n_resid / (n_resid - k)) else 1
    shock_draws <- shocks$residuals[idx, , drop = FALSE] * scale
    dim(shock_draws) <- c(n_sim, horizon, 3)
  } else if (!is.null(vcov_mat)) {
    L <- shock_factor(vcov_mat)  # vcov = L %*% t(L)
    # Draw standard normal: (n_sim * horizon) x 3
    Z <- matrix(stats::rnorm(n_sim * horizon * 3), nrow = n_sim * horizon, ncol = 3)
    # Transform to correlated shocks
    shock_draws <- Z %*% t(L)  # (n_sim*horizon) x 3
    # Reshape into array: n_sim x horizon x 3
    dim(shock_draws) <- c(n_sim, horizon, 3)
  } else {
    shock_draws <- array(0, dim = c(n_sim, horizon, 3))
  }

  # ---- Baseline path (no shocks) ----
  baseline <- numeric(horizon + 1)
  baseline[1] <- debt
  for (t in seq_len(horizon)) {
    baseline[t + 1] <- baseline[t] * (1 + r_path[t]) / (1 + g_path[t]) - pb_path[t]
  }

  # ---- Simulate ----
  sim_mat <- matrix(NA_real_, nrow = n_sim, ncol = horizon + 1)
  sim_mat[, 1] <- debt
  dev <- matrix(0, nrow = n_sim, ncol = 3)  # deviations from the baseline

  for (t in seq_len(horizon)) {
    carried <- if (is.null(var_coef)) 0 else dev %*% t(var_coef)
    dev <- carried + matrix(shock_draws[, t, ], ncol = 3)

    g_t  <- g_path[t]  + dev[, 1]
    r_t  <- r_path[t]  + dev[, 2]
    pb_t <- pb_path[t] + dev[, 3]

    sim_mat[, t + 1] <- sim_mat[, t] * (1 + r_t) / (1 + g_t) - pb_t
  }

  # ---- Quantiles ----
  q_mat <- apply(sim_mat, 2, stats::quantile, probs = confidence)
  if (length(confidence) == 1) {
    q_mat <- matrix(q_mat, nrow = 1)
  }
  rownames(q_mat) <- paste0("q", confidence * 100)
  colnames(q_mat) <- paste0("t", 0:horizon)

  # ---- Probability of exceeding thresholds at terminal year ----
  terminal <- sim_mat[, horizon + 1]
  prob_above <- list(
    "60%"  = mean(terminal > 0.60),
    "90%"  = mean(terminal > 0.90),
    "120%" = mean(terminal > 1.20)
  )

  structure(
    list(
      simulations = sim_mat,
      quantiles   = q_mat,
      baseline    = baseline,
      confidence  = confidence,
      horizon     = horizon,
      prob_above  = prob_above,
      n_sim       = n_sim
    ),
    class = "dk_fan"
  )
}


# Factor L with vcov = L %*% t(L). chol() needs every shock to vary, so a
# covariance matrix with a shock switched off goes through its eigenvalues.
shock_factor <- function(vcov) {
  if (!all(is.finite(vcov)) || !isSymmetric(unname(vcov))) {
    cli_abort("The shock covariance matrix must be symmetric, with no missing or infinite values.")
  }
  L <- tryCatch(t(chol(vcov)), error = function(e) NULL)
  if (!is.null(L)) return(L)

  ev <- eigen(vcov, symmetric = TRUE)
  if (min(ev$values) < -1e-8 * max(abs(ev$values))) {
    cli_abort("The shock covariance matrix is not valid: it has a negative eigenvalue.")
  }
  ev$vectors %*% diag(sqrt(pmax(ev$values, 0)))
}


# 10 to "10th", 2.5 to "2.5th"
ordinal <- function(x) {
  x <- round(x, 1)
  suffix <- "th"
  if (x == floor(x) && !(x %% 100) %in% 11:13) {
    suffix <- switch(as.character(x %% 10), "1" = "st", "2" = "nd", "3" = "rd", "th")
  }
  paste0(x, suffix)
}


#' @export
print.dk_fan <- function(x, ...) {
  cli_h1("Stochastic Debt Fan Chart")
  cli_bullets(c(
    "*" = "Simulations: {x$n_sim}",
    "*" = "Horizon: {x$horizon} years",
    "*" = "Initial debt: {fmt_pct(x$baseline[1])} of GDP",
    "*" = "Baseline terminal debt: {fmt_pct(x$baseline[x$horizon + 1])} of GDP"
  ))

  cli_bullets(c("*" = "Median terminal debt: {fmt_pct(stats::quantile(x$simulations[, x$horizon + 1], 0.5))} of GDP"))

  cli_bullets(c("*" = "Probability debt exceeds thresholds at horizon:"))
  for (nm in names(x$prob_above)) {
    cat(sprintf("    %s of GDP: %s\n", nm, fmt_pct(x$prob_above[[nm]])))
  }
  invisible(x)
}


#' @export
plot.dk_fan <- function(x, main = "Stochastic Debt Projection", ...) {
  h <- x$horizon
  tt <- 0:h
  q <- x$quantiles * 100
  baseline <- x$baseline * 100
  conf <- x$confidence

  # Determine y range
  y_range <- range(q, baseline, na.rm = TRUE)
  y_pad <- diff(y_range) * 0.05
  y_lim <- c(y_range[1] - y_pad, y_range[2] + y_pad)

  do.call(plot, utils::modifyList(list(
    tt, baseline,
    type = "n",
    xlab = "Year",
    ylab = "Debt / GDP (%)",
    ylim = y_lim,
    main = main,
    xaxt = "n"
  ), list(...)))
  axis(1, at = tt)
  grid(col = "grey90")

  # Draw shaded fan bands (symmetric pairs from outer to inner)
  n_q <- length(conf)
  # Pair quantiles: (1st, last), (2nd, 2nd-last), etc.
  # Colors go from light to dark for inner bands
  alphas <- c(0.15, 0.25, 0.35, 0.45, 0.55)
  band_colours <- vapply(alphas, function(a) adjustcolor("steelblue", alpha.f = a), "")

  # Find symmetric pairs
  mid <- ceiling(n_q / 2)
  pair_idx <- 1
  bands <- character(0)
  for (i in seq_len(mid)) {
    j <- n_q - i + 1
    if (i >= j) break
    lower_row <- i
    upper_row <- j
    col_idx <- min(pair_idx, length(band_colours))
    polygon(
      c(tt, rev(tt)),
      c(q[lower_row, ], rev(q[upper_row, ])),
      col = band_colours[col_idx],
      border = NA
    )
    bands <- c(bands, sprintf("%s to %s percentile", ordinal(conf[i] * 100),
                              ordinal(conf[j] * 100)))
    pair_idx <- pair_idx + 1
  }

  # Draw median if present
  median_row <- which(abs(conf - 0.5) < 1e-8)
  if (length(median_row) == 1) {
    lines(tt, q[median_row, ], col = "steelblue", lwd = 2, lty = 2)
  }

  # Draw baseline
  lines(tt, baseline, col = "black", lwd = 2.5)

  # Reference lines
  marks <- c(60, 90, 120)
  mark_cols <- c("darkgreen", "orange", "red")
  shown <- marks > y_lim[1] & marks < y_lim[2]
  abline(h = marks[shown], lty = 3, col = mark_cols[shown], lwd = 1)

  # Legend: only what is drawn
  has_median <- length(median_row) == 1
  n_b <- length(bands)
  # Bands are drawn on top of each other, so inner ones look darker
  shades <- 1 - cumprod(1 - alphas[pmin(seq_len(n_b), length(alphas))])
  band_keys <- vapply(shades, function(a) adjustcolor("steelblue", alpha.f = a), "")
  legend(
    "topleft",
    legend = c("Baseline", if (has_median) "Median", bands,
               if (any(shown)) paste0(marks[shown], "% of GDP")),
    col = c("black", if (has_median) "steelblue",
            band_keys, mark_cols[shown]),
    lwd = c(2.5, if (has_median) 2, rep(8, n_b), rep(1, sum(shown))),
    lty = c(1, if (has_median) 2, rep(1, n_b), rep(3, sum(shown))),
    bty = "n", cex = 0.8
  )

  invisible(x)
}
