# IMF-Style Stress Tests

Applies six stress-test scenarios, based on those in the IMF's debt
sustainability framework, to a baseline debt projection using the debt
dynamics equation:

## Usage

``` r
dk_stress_test(
  debt,
  interest_rate,
  gdp_growth,
  primary_balance,
  horizon = 5,
  growth_shock = -0.01,
  interest_shock = 0.02,
  exchange_shock = 0.15,
  fx_share = 0,
  pb_shock = -0.01,
  contingent_shock = 0.1,
  calibrate = NULL
)
```

## Arguments

- debt:

  Numeric scalar. Initial debt-to-GDP ratio.

- interest_rate:

  Numeric scalar or vector of length `horizon`. Baseline nominal
  effective interest rate.

- gdp_growth:

  Numeric scalar or vector of length `horizon`. Baseline nominal GDP
  growth rate.

- primary_balance:

  Numeric scalar or vector of length `horizon`. Baseline primary balance
  as a share of GDP (positive = surplus).

- horizon:

  Integer scalar. Projection horizon in years. Default `5`.

- growth_shock:

  Numeric scalar. Size of the reduction in GDP growth applied in the
  first two years. The sign is ignored: `-0.01` (default) and `0.01`
  both mean 1 pp lower growth.

- interest_shock:

  Numeric scalar. Percentage-point increase in the interest rate.
  Default `0.02` (200 basis points).

- exchange_shock:

  Numeric scalar. Depreciation applied to foreign-currency debt,
  measured as the IMF does: the rise in the local-currency price of
  foreign currency. Default `0.15` (foreign currency costs 15 per cent
  more).

- fx_share:

  Numeric scalar. Share of debt denominated in foreign currency. Default
  `0`.

- pb_shock:

  Numeric scalar. Size of the deterioration in the primary balance in
  the first two years. The sign is ignored: `-0.01` (default) and `0.01`
  both mean a primary balance 1 pp of GDP lower.

- contingent_shock:

  Numeric scalar. One-off increase in debt-to-GDP from contingent
  liabilities materialising. Default `0.10`.

- calibrate:

  Optional named list for data-driven shock calibration. Should contain
  numeric vectors `gdp_growth_hist`, `interest_rate_hist`, and
  `primary_balance_hist`. When provided, shock sizes are computed as one
  standard deviation of each historical series, replacing the fixed
  defaults. When `NULL` (default), the fixed defaults are used.

## Value

An S3 object of class `dk_stress` containing:

- scenarios:

  A `data.frame` with columns `year`, `baseline`, `growth`,
  `interest_rate`, `exchange_rate`, `primary_balance`, `combined`, and
  `contingent`.

- terminal:

  Named numeric vector of terminal debt-to-GDP under each scenario.

- inputs:

  A list storing all input parameters.

## Details

\$\$d\_{t+1} = \frac{1 + r_t}{1 + g_t} d_t - pb_t + sfa_t\$\$

The six scenarios are:

1.  **Growth shock**: GDP growth reduced by `growth_shock` for the first
    two years.

2.  **Interest rate shock**: interest rate increased by `interest_shock`
    for the full horizon.

3.  **Exchange rate shock**: debt increases by
    `debt * fx_share * exchange_shock` in year 1 (one-off stock-flow
    adjustment from currency depreciation). With the default
    `fx_share = 0` it does nothing.

4.  **Primary balance shock**: primary balance reduced by `pb_shock` for
    the first two years.

5.  **Combined shock**: simultaneous growth shock of `growth_shock / 2`
    and interest rate shock of `interest_shock / 2`. This mix is the
    package's own, and usually ends below the interest rate shock on its
    own.

6.  **Contingent liabilities**: one-off debt increase of
    `contingent_shock` in year 1.

These are simpler than the IMF's own tests, and not the same size. The
IMF's combined shock applies the largest effect of the individual shocks
to every variable, while the one here applies half of the growth and
interest rate shocks and leaves the others out, so it is milder. (The
framework of the IMF and World Bank for low-income countries does halve
the shocks it combines, but it combines all of them.) The interest rate
shock is harsher: here it reaches all debt at once, and in the IMF's
example (Figure 4 of the note) the average rate takes years to rise. In
the IMF's tests a worse deficit also raises the interest rate, and lower
growth also worsens the primary balance; here each shock moves only its
own variable. To include such effects, run
[`dk_project()`](https://charlescoverdale.github.io/debtkit/reference/dk_project.md)
on paths of your own.

The IMF replaced this framework in 2022 with the Sovereign Risk and Debt
Sustainability Framework, which works differently and is not implemented
here.

## References

International Monetary Fund (2013). *Staff Guidance Note for Public Debt
Sustainability Analysis in Market-Access Countries*. IMF Policy Paper.
[doi:10.5089/9781498341844.007](https://doi.org/10.5089/9781498341844.007)

International Monetary Fund (2022). *Staff Guidance Note on the
Sovereign Risk and Debt Sustainability Framework for Market Access
Countries*. IMF Policy Paper.
[doi:10.5089/9798400216862.007](https://doi.org/10.5089/9798400216862.007)

## Examples

``` r
st <- dk_stress_test(
  debt = 0.90,
  interest_rate = 0.03,
  gdp_growth = 0.04,
  primary_balance = 0.01,
  fx_share = 0.20
)
st
#> 
#> ── IMF-Style Stress Test Scenarios ─────────────────────────────────────────────
#> • Horizon: 5 years
#> • Initial debt/GDP: 90%
#> 
#> Terminal debt/GDP by scenario:
#> 
#>  Scenario               Terminal Diff  
#>  Baseline               80.9%    0 pp  
#>  Growth shock           82.5%    1.7 pp
#>  Interest rate shock    89.3%    8.5 pp
#>  Exchange rate shock    83.4%    2.6 pp
#>  Primary balance shock  82.8%    1.9 pp
#>  Combined shock         85.9%    5 pp  
#>  Contingent liabilities 90.5%    9.6 pp
plot(st)
```
