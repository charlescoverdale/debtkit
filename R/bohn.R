#' Bohn's Fiscal Reaction Function Test
#'
#' Estimates the fiscal reaction function following Bohn (1998):
#' `pb(t) = rho * d(t-1) + alpha * Z(t) + epsilon(t)`,
#' where `pb` is the primary balance-to-GDP ratio, `d` is lagged
#' debt-to-GDP, and `Z` is a matrix of control variables.
#'
#' A positive `rho` means that the government has raised its primary surplus when
#' its debt was higher. Bohn (1998) shows that this is enough for a government to
#' keep within its budget in the long run, on two further conditions: everything
#' else that moves the primary balance stays within bounds, and future income has a
#' finite present value (Proposition 1 of his technical appendix). This function
#' looks only at `rho`. It does not test the other two, and a response in the past
#' is no promise for the future.
#'
#' @section How far to trust the p-value:
#' Annual debt moves slowly, and it is built from past primary balances. With such
#' data the usual t test finds a response too often when there is none. It was tried
#' on simulated governments that never respond to their debt, with the interest rate
#' a point below growth. In samples of 20 to 80 years it found a positive response at
#' the 5 per cent level in 9 to 18 per cent of them, where 2.5 would be right. The
#' worst case was 30 per cent, with interest above growth and a primary balance that
#' is slow to return to its average. Newey-West errors (`robust_se = TRUE`) don't cure
#' this, and with 20 or 30 years they often make it worse. The simulations are in
#' `paper/bohn_size.R` in the package's repository.
#'
#' Bohn points out that his t-statistics would also be significant by the critical
#' values of Dickey and Fuller, which are higher: about 2.9 at the 5 per cent level
#' with 50 observations (MacKinnon 2010). That is a sensible check on
#' `rho / rho_se` too.
#'
#' Bohn also finds that leaving out wartime spending and the business cycle hides the
#' response in US data. Use `controls` for variables like these.
#'
#' @section Quadratic method:
#' With `method = "quadratic"` the regression adds `rho2 * d(t-1)^2`, so the
#' response depends on the level of debt: it is `rho + 2 * rho2 * d`, and `rho`
#' alone is the response at zero debt. The function therefore also gives the
#' response at the latest debt level, the last value of `debt` among the rows the
#' regression uses, with a delta-method standard error.
#'
#' @param primary_balance Numeric vector of primary balance-to-GDP ratios.
#' @param debt Numeric vector of lagged debt-to-GDP ratios (same length as
#'   `primary_balance`).
#' @param controls Optional data.frame of control variables (same number of
#'   rows as `primary_balance`). Each column enters the regression as a
#'   separate regressor. Rows with missing values are left out.
#' @param method Character; `"ols"` (default) for a single OLS regression over
#'   the full sample, `"rolling"` for rolling-window regressions, or
#'   `"quadratic"` for a non-linear specification that includes a squared debt
#'   term, a simple check for what Ghosh et al. (2013) call fiscal fatigue: a
#'   response that weakens as debt rises.
#' @param window Integer; rolling window size. Required when
#'   `method = "rolling"`, ignored otherwise. At least one more than the number
#'   of coefficients (3 without controls).
#' @param robust_se Logical; if `TRUE`, compute Newey-West HAC standard errors
#'   using a Bartlett kernel with automatic bandwidth
#'   `floor(4*(n/100)^(2/9))`, where `n` is the number of observations in the
#'   regression (the window, for `method = "rolling"`). They allow for serial
#'   correlation, but not fully in short samples: see below. Default `FALSE`.
#'
#' @return An S3 object of class `dk_bohn` with components:
#' \describe{
#'   \item{rho}{Estimated fiscal response coefficient (full sample or last
#'     rolling window).}
#'   \item{rho_se}{Standard error of `rho`.}
#'   \item{rho_pvalue}{Two-sided p-value of the usual t test of rho = 0. It is too
#'     low when debt moves slowly.}
#'   \item{model}{The `lm` object from the full-sample (OLS/quadratic) or
#'     last-window (rolling) regression.}
#'   \item{method}{The method used (`"ols"`, `"rolling"`, or `"quadratic"`).}
#'   \item{rho_ts}{A data.frame with columns `index`, `rho`, `rho_lower`,
#'     `rho_upper` (95 percent interval, t distribution) if
#'     `method = "rolling"`; `NULL` otherwise.}
#'   \item{n_obs}{Number of observations used.}
#'   \item{robust_se}{Logical; whether HAC standard errors were used.}
#'   \item{rho2}{Coefficient on debt squared (only for `method = "quadratic"`).}
#'   \item{rho2_se}{Standard error of `rho2` (quadratic only).}
#'   \item{rho2_pvalue}{p-value for `rho2` (quadratic only).}
#'   \item{turning_point}{Debt level where the fiscal response is zero,
#'     `-rho/(2*rho2)` (quadratic only). The primary balance peaks there if
#'     `rho2 < 0`; at higher debt the response is negative.}
#'   \item{response, response_se, response_pvalue}{Fiscal response at
#'     `response_debt`, its standard error and p-value (quadratic only).}
#'   \item{response_debt}{The latest debt level (quadratic only).}
#' }
#'
#' @references
#' Bohn, H. (1998). "The Behavior of U.S. Public Debt and
#'   Deficits." \emph{Quarterly Journal of Economics}, 113(3), 949--963.
#'   \doi{10.1162/003355398555793}
#'
#' Bohn, H. (1998). "Technical Appendix to The Behavior of U.S. Public Debt and
#'   Deficits." \url{https://econ.ucsb.edu/~bohn/papers/qje98app.pdf}
#'
#' Ghosh, A.R., Kim, J.I., Mendoza, E.G., Ostry, J.D. and Qureshi, M.S.
#'   (2013). "Fiscal Fatigue, Fiscal Space and Debt Sustainability in Advanced
#'   Economies." \emph{The Economic Journal}, 123(566), F4--F30.
#'   \doi{10.1111/ecoj.12010}
#'
#' MacKinnon, J.G. (2010). "Critical Values for Cointegration Tests." Queen's
#'   Economics Department Working Paper No. 1227.
#'   \url{https://www.econ.queensu.ca/sites/econ.queensu.ca/files/qed_wp_1227.pdf}
#'
#' @examples
#' # Simulate data with positive fiscal response
#' set.seed(42)
#' n <- 50
#' debt <- cumsum(rnorm(n, 0.01, 0.02)) + 0.6
#' pb <- 0.04 * debt + rnorm(n, 0, 0.005)
#' result <- dk_bohn_test(pb, debt)
#' print(result)
#'
#' @export
dk_bohn_test <- function(primary_balance,
                         debt,
                         controls = NULL,
                         method = c("ols", "rolling", "quadratic"),
                         window = NULL,
                         robust_se = FALSE) {


  method <- match.arg(method)


  validate_numeric_vector(primary_balance, "primary_balance", min_length = 3)
  validate_numeric_vector(debt, "debt", min_length = 3)

  n <- length(primary_balance)
  if (length(debt) != n) {
    cli_abort("{.arg debt} must have the same length as {.arg primary_balance} ({n}).")
  }


  if (!is.null(controls)) {
    if (!is.data.frame(controls)) {
      cli_abort("{.arg controls} must be a data.frame or NULL.")
    }
    if (nrow(controls) != n) {
      cli_abort("{.arg controls} must have {n} rows, not {nrow(controls)}.")
    }
  }


  if (method == "rolling") {
    if (is.null(window)) {
      cli_abort("{.arg window} is required when {.arg method} is {.val rolling}.")
    }
    validate_positive_integer(window, "window")
    if (window > n) {
      cli_abort("{.arg window} ({window}) must not exceed sample size ({n}).")
    }
    n_coef <- 2L + NCOL(controls) * !is.null(controls)
    if (window <= n_coef) {
      cli_abort("{.arg window} must be at least {n_coef + 1} to estimate {n_coef} coefficients and their standard errors.")
    }
    if (window < 5) {
      cli_warn("{.arg window} is very small ({window}); estimates may be unreliable.")
    }
  }

  # ---- HAC (Newey-West) covariance matrix ----
  compute_hac <- function(fit) {
    X <- stats::model.matrix(fit)
    X <- X[, !is.na(stats::coef(fit)), drop = FALSE]
    e <- stats::residuals(fit)
    n_obs <- nrow(X)
    bandwidth <- floor(4 * (n_obs / 100)^(2/9))

    # Gamma_0
    S <- crossprod(X * e) / n_obs

    # Add lagged cross-products with Bartlett weights
    if (bandwidth > 0) {
      for (j in seq_len(bandwidth)) {
        w_j <- 1 - j / (bandwidth + 1)
        Gamma_j <- crossprod(X[(j + 1):n_obs, , drop = FALSE] * e[(j + 1):n_obs],
                             X[1:(n_obs - j), , drop = FALSE] * e[1:(n_obs - j)]) / n_obs
        S <- S + w_j * (Gamma_j + t(Gamma_j))
      }
    }

    XtX_inv <- solve(crossprod(X))
    n_obs * XtX_inv %*% S %*% XtX_inv
  }

  # ---- t test for a combination of coefficients (named weights) ----
  test_coef <- function(fit, weights) {
    est <- sum(weights * stats::coef(fit)[names(weights)])
    if (is.na(est)) {
      cli_abort("No response to {.arg debt} can be estimated: it does not vary, or is collinear with {.arg controls}.")
    }
    V <- if (robust_se) compute_hac(fit) else stats::vcov(fit)
    V <- V[names(weights), names(weights), drop = FALSE]
    se <- sqrt(drop(weights %*% V %*% weights))
    list(
      est    = est,
      se     = se,
      pvalue = 2 * stats::pt(abs(est / se), df = fit$df.residual,
                             lower.tail = FALSE)
    )
  }

  # ---- Build regression data ----
  reg_data <- data.frame(pb = primary_balance, debt = debt)
  if (!is.null(controls)) {
    taken <- intersect(names(controls), c("pb", "debt", "debt2"))
    if (length(taken)) {
      cli_abort("{.arg controls} must not have a column named {.val {taken}}. Give it another name.")
    }
    reg_data <- cbind(reg_data, controls)
  }

  # ---- Quadratic method ----
  if (method == "quadratic") {
    reg_data$debt2 <- debt^2
    fit <- stats::lm(pb ~ ., data = reg_data)
    linear <- test_coef(fit, c(debt = 1))
    square <- test_coef(fit, c(debt2 = 1))
    rho    <- linear$est
    rho2   <- square$est

    # rho alone is the response at zero debt, far outside the data
    n_used <- stats::nobs(fit)
    latest <- fit$model$debt[n_used]
    response <- test_coef(fit, c(debt = 1, debt2 = 2 * latest))

    turning_point <- if (abs(rho2) > 1e-15) -rho / (2 * rho2) else NA_real_

    return(structure(
      list(
        rho          = rho,
        rho_se       = linear$se,
        rho_pvalue   = linear$pvalue,
        model        = fit,
        method       = "quadratic",
        rho_ts       = NULL,
        n_obs        = n_used,
        robust_se    = robust_se,
        rho2         = rho2,
        rho2_se      = square$se,
        rho2_pvalue  = square$pvalue,
        turning_point = turning_point,
        response        = response$est,
        response_se     = response$se,
        response_pvalue = response$pvalue,
        response_debt   = latest
      ),
      class = "dk_bohn"
    ))
  }

  # ---- OLS method ----
  if (method == "ols") {
    fit <- stats::lm(pb ~ ., data = reg_data)
    test <- test_coef(fit, c(debt = 1))

    out <- structure(
      list(
        rho        = test$est,
        rho_se     = test$se,
        rho_pvalue = test$pvalue,
        model      = fit,
        method     = "ols",
        rho_ts     = NULL,
        n_obs      = stats::nobs(fit),
        robust_se  = robust_se
      ),
      class = "dk_bohn"
    )
    return(out)
  }

  # ---- Rolling method ----
  n_windows <- n - window + 1
  rho_vec   <- numeric(n_windows)
  se_vec    <- numeric(n_windows)
  pval_vec  <- numeric(n_windows)
  t_crit    <- numeric(n_windows)

  last_fit <- NULL

  for (i in seq_len(n_windows)) {
    idx <- i:(i + window - 1)
    win_data <- reg_data[idx, , drop = FALSE]
    fit_i <- stats::lm(pb ~ ., data = win_data)
    test_i <- test_coef(fit_i, c(debt = 1))

    rho_vec[i]  <- test_i$est
    se_vec[i]   <- test_i$se
    pval_vec[i] <- test_i$pvalue
    t_crit[i]   <- stats::qt(0.975, fit_i$df.residual)

    last_fit <- fit_i
  }

  # 95% confidence band
  rho_lower <- rho_vec - t_crit * se_vec
  rho_upper <- rho_vec + t_crit * se_vec

  rho_ts <- data.frame(
    index     = seq(window, n),
    rho       = rho_vec,
    rho_lower = rho_lower,
    rho_upper = rho_upper
  )

  # Use last window for headline results
  rho_last   <- rho_vec[n_windows]
  se_last    <- se_vec[n_windows]
  pval_last  <- pval_vec[n_windows]

  structure(
    list(
      rho        = rho_last,
      rho_se     = se_last,
      rho_pvalue = pval_last,
      model      = last_fit,
      method     = "rolling",
      rho_ts     = rho_ts,
      n_obs      = sum(stats::complete.cases(reg_data)),
      window     = window,
      robust_se  = robust_se
    ),
    class = "dk_bohn"
  )
}


#' @export
print.dk_bohn <- function(x, ...) {
  cli_h1("Bohn Fiscal Reaction Function")
  se_label <- if (isTRUE(x$robust_se)) " (HAC)" else ""
  cli_bullets(c(
    "*" = "Method: {x$method}{se_label}",
    "*" = "Observations: {x$n_obs}"
  ))
  if (x$method == "rolling") {
    cli_bullets(c("*" = "Window size: {x$window}. The figures below are for the last window."))
  }
  cli_bullets(c(
    "*" = "rho = {round(x$rho, 4)} (SE = {round(x$rho_se, 4)}, p = {format.pval(x$rho_pvalue, digits = 3)})"
  ))
  if (x$method == "quadratic" && !is.null(x$rho2)) {
    cli_bullets(c(
      "*" = "rho2 = {round(x$rho2, 6)} (SE = {round(x$rho2_se, 6)}, p = {format.pval(x$rho2_pvalue, digits = 3)})"
    ))
    if (!is.na(x$turning_point)) {
      cli_bullets(c(
        "*" = "Turning point (debt/GDP): {round(x$turning_point, 3)}"
      ))
    }
    cli_bullets(c(
      "*" = "Response at latest debt ({round(x$response_debt, 3)}): {round(x$response, 4)} (SE = {round(x$response_se, 4)}, p = {format.pval(x$response_pvalue, digits = 3)})"
    ))
  }
  cli_bullets(c("!" = "Debt moves slowly, so p-values like these are often too low. See {.code ?dk_bohn_test}."))
  invisible(x)
}


#' @export
plot.dk_bohn <- function(x, main = NULL, ...) {
  if (is.null(main)) {
    main <- switch(x$method,
      rolling   = "Rolling Bohn Fiscal Response Coefficient",
      quadratic = "Bohn Fiscal Response at Latest Debt (Quadratic)",
      "Bohn Fiscal Response Coefficient (OLS)"
    )
  }

  if (x$method == "rolling") {
    # Rolling rho with confidence band
    ts <- x$rho_ts
    y_range <- range(c(ts$rho_lower, ts$rho_upper), na.rm = TRUE)
    y_pad <- diff(y_range) * 0.1
    y_lim <- c(y_range[1] - y_pad, y_range[2] + y_pad)

    do.call(plot, utils::modifyList(list(
      ts$index, ts$rho,
      type = "n",
      xlab = "End of window (observation index)",
      ylab = expression(hat(rho)),
      ylim = y_lim,
      main = main
    ), list(...)))
    grid(col = "grey90")

    polygon(
      c(ts$index, rev(ts$index)),
      c(ts$rho_lower, rev(ts$rho_upper)),
      col = adjustcolor("steelblue", alpha.f = 0.25),
      border = NA
    )
    lines(ts$index, ts$rho, col = "steelblue", lwd = 2)
    abline(h = 0, lty = 2, col = "red", lwd = 1.5)
    legend(
      "topright",
      legend = c(expression(hat(rho)), "95% CI", expression(rho == 0)),
      col = c("steelblue", adjustcolor("steelblue", 0.25), "red"),
      lwd = c(2, 8, 1.5),
      lty = c(1, 1, 2),
      bty = "n"
    )
  } else {
    # OLS / quadratic: the tested response + CI bar, from the reported SE,
    # which confint() on the model would not use when it is robust
    quadratic <- x$method == "quadratic"
    rho <- if (quadratic) x$response else x$rho
    se <- if (quadratic) x$response_se else x$rho_se
    ci <- rho + c(-1, 1) * stats::qt(0.975, x$model$df.residual) * se

    old_par <- par(mar = c(4, 4.5, 3, 1))
    on.exit(par(old_par))

    do.call(plot, utils::modifyList(list(
      1, rho,
      xlim = c(0.5, 1.5),
      ylim = range(c(ci, 0)) * c(1.2, 1.2),
      pch = 19, cex = 1.5,
      col = "steelblue",
      xaxt = "n",
      xlab = "",
      ylab = if (quadratic) "Response to debt" else expression(hat(rho)),
      main = main
    ), list(...)))
    grid(col = "grey90")
    arrows(1, ci[1], 1, ci[2], angle = 90, code = 3, length = 0.15,
           col = "steelblue", lwd = 2)
    abline(h = 0, lty = 2, col = "red", lwd = 1.5)
    legend(
      "topright",
      legend = if (quadratic) {
        expression("Response" %+-% "95% CI", "No response")
      } else {
        expression(hat(rho) %+-% "95% CI", rho == 0)
      },
      col = c("steelblue", "red"),
      lwd = c(2, 1.5),
      lty = c(1, 2),
      pch = c(19, NA),
      bty = "n"
    )
  }
  invisible(x)
}
