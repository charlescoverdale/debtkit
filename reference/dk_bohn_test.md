# Bohn's Fiscal Reaction Function Test

Estimates the fiscal reaction function following Bohn (1998):
`pb(t) = rho * d(t-1) + alpha * Z(t) + epsilon(t)`, where `pb` is the
primary balance-to-GDP ratio, `d` is lagged debt-to-GDP, and `Z` is a
matrix of control variables.

## Usage

``` r
dk_bohn_test(
  primary_balance,
  debt,
  controls = NULL,
  method = c("ols", "rolling", "quadratic"),
  window = NULL,
  robust_se = FALSE
)
```

## Arguments

- primary_balance:

  Numeric vector of primary balance-to-GDP ratios.

- debt:

  Numeric vector of lagged debt-to-GDP ratios (same length as
  `primary_balance`).

- controls:

  Optional data.frame of control variables (same number of rows as
  `primary_balance`). Each column enters the regression as a separate
  regressor. Rows with missing values are left out.

- method:

  Character; `"ols"` (default) for a single OLS regression over the full
  sample, `"rolling"` for rolling-window regressions, or `"quadratic"`
  for a non-linear specification that includes a squared debt term, a
  simple check for what Ghosh et al. (2013) call fiscal fatigue: a
  response that weakens as debt rises.

- window:

  Integer; rolling window size. Required when `method = "rolling"`,
  ignored otherwise. At least one more than the number of coefficients
  (3 without controls).

- robust_se:

  Logical; if `TRUE`, compute Newey-West HAC standard errors using a
  Bartlett kernel with automatic bandwidth `floor(4*(n/100)^(2/9))`,
  where `n` is the number of observations in the regression (the window,
  for `method = "rolling"`). This corrects for serial correlation in
  fiscal data. Default `FALSE`.

## Value

An S3 object of class `dk_bohn` with components:

- rho:

  Estimated fiscal response coefficient (full sample or last rolling
  window).

- rho_se:

  Standard error of `rho`.

- rho_pvalue:

  p-value for the test H0: rho = 0.

- sustainable:

  Logical; `TRUE` if `rho > 0` and `rho_pvalue < 0.05`. For
  `method = "quadratic"`, `TRUE` if `response > 0` and
  `response_pvalue < 0.05`.

- model:

  The `lm` object from the full-sample (OLS/quadratic) or last-window
  (rolling) regression.

- method:

  The method used (`"ols"`, `"rolling"`, or `"quadratic"`).

- rho_ts:

  A data.frame with columns `index`, `rho`, `rho_lower`, `rho_upper` (95
  percent interval, t distribution) if `method = "rolling"`; `NULL`
  otherwise.

- n_obs:

  Number of observations used.

- robust_se:

  Logical; whether HAC standard errors were used.

- rho2:

  Coefficient on debt squared (only for `method = "quadratic"`).

- rho2_se:

  Standard error of `rho2` (quadratic only).

- rho2_pvalue:

  p-value for `rho2` (quadratic only).

- turning_point:

  Debt level where the fiscal response is zero, `-rho/(2*rho2)`
  (quadratic only). The primary balance peaks there if `rho2 < 0`; at
  higher debt the response is negative.

- response, response_se, response_pvalue:

  Fiscal response at `response_debt`, its standard error and p-value
  (quadratic only).

- response_debt:

  The latest debt level (quadratic only).

## Details

A positive and statistically significant `rho` indicates that the
government systematically raises the primary surplus in response to
rising debt, satisfying a sufficient condition for debt sustainability.

With `method = "quadratic"` the regression adds `rho2 * d(t-1)^2`, so
the response depends on the level of debt: it is `rho + 2 * rho2 * d`,
and `rho` alone is the response at zero debt. The verdict therefore
tests the response at the latest debt level, the last value of `debt`,
with a delta-method standard error.

## References

Bohn, H. (1998). "The Behavior of U.S. Public Debt and Deficits."
*Quarterly Journal of Economics*, 113(3), 949–963.
[doi:10.1162/003355398555793](https://doi.org/10.1162/003355398555793)

Ghosh, A.R., Kim, J.I., Mendoza, E.G., Ostry, J.D. and Qureshi, M.S.
(2013). "Fiscal Fatigue, Fiscal Space and Debt Sustainability in
Advanced Economies." *The Economic Journal*, 123(566), F4–F30.
[doi:10.1111/ecoj.12010](https://doi.org/10.1111/ecoj.12010)

## Examples

``` r
# Simulate data with positive fiscal response
set.seed(42)
n <- 50
debt <- cumsum(rnorm(n, 0.01, 0.02)) + 0.6
pb <- 0.04 * debt + rnorm(n, 0, 0.005)
result <- dk_bohn_test(pb, debt)
print(result)
#> 
#> ── Bohn Fiscal Reaction Function ───────────────────────────────────────────────
#> • Method: ols
#> • Observations: 50
#> • rho = 0.0365 (SE = 0.0058, p = 8.47e-08)
#> ✔ Sustainable: rho > 0 and significant at 5% level.
```
