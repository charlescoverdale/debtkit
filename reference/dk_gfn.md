# Gross Financing Needs

Computes gross financing needs (GFN) as a share of GDP over a projection
horizon. GFN represents the total amount of new borrowing a government
requires each year to cover its primary deficit, interest payments, and
maturing debt:

## Usage

``` r
dk_gfn(
  debt,
  interest_rate,
  maturity_profile,
  primary_balance,
  horizon = 5,
  gdp_growth = NULL,
  average_maturity = NULL
)
```

## Arguments

- debt:

  Numeric scalar. Initial debt-to-GDP ratio.

- interest_rate:

  Numeric scalar or vector of length `horizon`. Effective nominal
  interest rate on government debt.

- maturity_profile:

  Numeric vector or scalar. If a vector, gives the share of GDP maturing
  in each year of the horizon. If a scalar, interpreted as the average
  maturity in years; debt is assumed to mature uniformly at
  `debt / maturity_profile` per year. With `horizon = 1` a single value
  could mean either. A value below 1 and no larger than `debt` is then
  read as the share of GDP maturing, with a message; a value of 1 or
  more and larger than `debt` as an average maturity; anything else is
  an error. Use `average_maturity` to avoid the question.

- primary_balance:

  Numeric scalar or vector of length `horizon`. Primary balance as a
  share of GDP (positive = surplus).

- horizon:

  Integer scalar. Projection horizon in years. Default `5`.

- gdp_growth:

  Numeric scalar or vector of length `horizon`. Nominal GDP growth rate.
  If `NULL` (default), GDP is assumed not to grow.

- average_maturity:

  Numeric scalar. Average maturity of the debt in years, given instead
  of `maturity_profile`.

## Value

A `data.frame` with columns:

- year:

  Year index (1 to `horizon`).

- primary_deficit:

  Primary deficit (negative of primary balance).

- interest_payments:

  Interest payments as a share of GDP.

- maturing_debt:

  Maturing debt as a share of GDP.

- gfn:

  Total gross financing needs as a share of GDP.

## Details

\$\$GFN_t = -pb_t + \frac{r_t}{1 + g_t} d\_{t-1} + m_t\$\$

where \\pb\\ is the primary balance (positive = surplus), \\r\\ is the
effective interest rate, \\g\\ is nominal GDP growth, \\d\_{t-1}\\ is
debt-to-GDP at the end of the previous year, and \\m\\ is maturing debt
as a share of GDP. Interest is paid on last year's debt but divided by
this year's GDP, hence the \\1 + g_t\\. Debt follows the same equation
as in
[`dk_project()`](https://charlescoverdale.github.io/debtkit/reference/dk_project.md),
without a stock-flow adjustment, so interest here equals the interest
effect in
[`dk_project()`](https://charlescoverdale.github.io/debtkit/reference/dk_project.md)
and
[`dk_decompose()`](https://charlescoverdale.github.io/debtkit/reference/dk_decompose.md).

Without `gdp_growth`, GDP is assumed not to grow (\\g = 0\\). If GDP
does grow, that overstates interest, and by more each year, so a message
says so.

## References

International Monetary Fund (2013). *Staff Guidance Note for Public Debt
Sustainability Analysis in Market-Access Countries*. IMF Policy Paper.
[doi:10.5089/9781498341844.007](https://doi.org/10.5089/9781498341844.007)

## Examples

``` r
# Scalar average maturity of 7 years
dk_gfn(debt = 0.90, interest_rate = 0.03,
       maturity_profile = 7, primary_balance = -0.02,
       gdp_growth = 0.04)
#> 
#> ── Gross Financing Needs (% of GDP) 
#> 
#>   Year      Deficit   Interest   Maturing        GFN 
#> ---------------------------------------------------- 
#>   1            2.0%       2.6%      12.9%      17.5%
#>   2            2.0%       2.6%      12.9%      17.5%
#>   3            2.0%       2.7%      12.9%      17.5%
#>   4            2.0%       2.7%      12.9%      17.6%
#>   5            2.0%       2.7%      12.9%      17.6%

# Explicit maturity profile
dk_gfn(debt = 0.90, interest_rate = 0.03,
       maturity_profile = c(0.15, 0.12, 0.10, 0.08, 0.05),
       primary_balance = -0.02, gdp_growth = 0.04)
#> 
#> ── Gross Financing Needs (% of GDP) 
#> 
#>   Year      Deficit   Interest   Maturing        GFN 
#> ---------------------------------------------------- 
#>   1            2.0%       2.6%      15.0%      19.6%
#>   2            2.0%       2.6%      12.0%      16.6%
#>   3            2.0%       2.7%      10.0%      14.7%
#>   4            2.0%       2.7%       8.0%      12.7%
#>   5            2.0%       2.7%       5.0%       9.7%
```
