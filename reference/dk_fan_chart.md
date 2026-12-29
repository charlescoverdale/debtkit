# Stochastic Debt Fan Chart

Projects debt-to-GDP paths via Monte Carlo simulation using the standard
debt dynamics equation. In each year, correlated shocks to growth, the
interest rate, and the primary balance are drawn and added to the
baseline paths. The result is a fan chart showing the distribution of
projected debt paths.

## Usage

``` r
dk_fan_chart(
  debt,
  interest_rate,
  gdp_growth,
  primary_balance,
  shocks = NULL,
  shock_vcov = NULL,
  n_sim = 1000L,
  horizon = 5L,
  confidence = c(0.1, 0.25, 0.5, 0.75, 0.9),
  seed = NULL
)
```

## Arguments

- debt:

  Numeric scalar; initial debt-to-GDP ratio.

- interest_rate:

  Numeric scalar or vector of length `horizon`; baseline interest rate
  path.

- gdp_growth:

  Numeric scalar or vector of length `horizon`; baseline GDP growth
  path.

- primary_balance:

  Numeric scalar or vector of length `horizon`; baseline primary
  balance-to-GDP path.

- shocks:

  A `dk_shocks` object (from
  [`dk_estimate_shocks()`](https://charlescoverdale.github.io/debtkit/reference/dk_estimate_shocks.md))
  providing the shock distribution. With neither `shocks` nor
  `shock_vcov` every path is the baseline, and a warning says so.

- shock_vcov:

  Optional 3x3 variance-covariance matrix (alternative to `shocks`).
  Rows/columns ordered: growth, interest_rate, primary_balance. A zero
  variance switches a shock off. Ignored if `shocks` is provided.

- n_sim:

  Integer; number of Monte Carlo simulations (default 1000).

- horizon:

  Integer; projection horizon in years (default 5).

- confidence:

  Numeric vector of quantile levels for fan bands (default
  `c(0.10, 0.25, 0.50, 0.75, 0.90)`).

- seed:

  Optional integer seed for reproducibility.

## Value

An S3 object of class `dk_fan` with components:

- simulations:

  Matrix of dimension `n_sim` x (`horizon` + 1) containing all simulated
  debt paths.

- quantiles:

  Matrix of quantiles at each time step, with rows corresponding to the
  `confidence` levels.

- baseline:

  Numeric vector of length `horizon` + 1; the deterministic baseline
  debt path.

- confidence:

  The quantile levels used.

- horizon:

  The projection horizon.

- prob_above:

  Named list with the probability of debt exceeding 60 percent, 90
  percent, and 120 percent of GDP at the terminal year.

## Persistence of shocks

With shocks from
[`dk_estimate_shocks()`](https://charlescoverdale.github.io/debtkit/reference/dk_estimate_shocks.md)
by `method = "var"` or `"bootstrap"`, shocks persist as the estimated
VAR(1) says they do: the deviation from the baseline in year t is
\$\$u_t = A u\_{t-1} + e_t, \quad u_0 = 0\$\$ where `A` is
`var_coefficients` and `e` is a new draw, from a multivariate normal
distribution or, for `"bootstrap"`, from the residuals, scaled to have
that same covariance matrix. This follows Celasun, Debrun and Ostry
(2006), who draw from the residual covariance matrix and let the VAR
generate the paths. They differ in centring the paths on the VAR's own
forecast, not on a baseline you supply, and in taking the primary
balance from an estimated fiscal reaction function.

With `method = "normal"` or `shock_vcov`, the draws are independent from
one year to the next and shocks do not persist.

## What the bands leave out

The simulations take the estimated size, correlation and persistence of
the shocks as exact. They were measured from a few decades of data at
most, so the true range is wider than the bands, most of all with few
years of data or shocks that die out slowly. The bands also describe
shocks like those of the past, not the chance of a change in policy.

## Random number generation

Passing `seed` calls [`set.seed()`](https://rdrr.io/r/base/Random.html)
and does not restore the previous state, so the caller's random stream
is left reseeded after the call. This is deliberate: a save-and-restore
implementation was removed at CRAN's request in 0.1.2 because it
manipulated `.GlobalEnv`. If you need to continue a reproducible stream
afterwards, call [`set.seed()`](https://rdrr.io/r/base/Random.html)
again yourself, or omit `seed` and seed the surrounding script instead.

## References

Celasun, O., Debrun, X. and Ostry, J.D. (2006). "Primary Surplus
Behavior and Risks to Fiscal Sustainability in Emerging Market
Countries: A 'Fan-Chart' Approach." *IMF Staff Papers*, 53(3), 401–425.
[doi:10.2307/30035919](https://doi.org/10.2307/30035919)

## Examples

``` r
set.seed(1)
n <- 30
g <- rnorm(n, 0.02, 0.015)
r <- rnorm(n, 0.03, 0.01)
pb <- rnorm(n, -0.02, 0.01)
shocks <- dk_estimate_shocks(g, r, pb)

fan <- dk_fan_chart(
  debt = 0.90,
  interest_rate = 0.03,
  gdp_growth = 0.02,
  primary_balance = -0.02,
  shocks = shocks,
  n_sim = 500,
  horizon = 10,
  seed = 42
)
print(fan)
#> 
#> ── Stochastic Debt Fan Chart ───────────────────────────────────────────────────
#> • Simulations: 500
#> • Horizon: 10 years
#> • Initial debt: 90% of GDP
#> • Baseline terminal debt: 120.1% of GDP
#> • Median terminal debt: 120.5% of GDP
#> • Probability debt exceeds thresholds at horizon:
#>     60% of GDP: 100%
#>     90% of GDP: 100%
#>     120% of GDP: 53.8%
```
