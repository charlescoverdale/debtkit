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
  share_due = NULL
)
```

## Arguments

- debt:

  Numeric scalar. Initial debt-to-GDP ratio.

- interest_rate:

  Numeric scalar or vector of length `horizon`. Effective nominal
  interest rate on government debt.

- maturity_profile:

  Numeric vector of length `horizon`: the debt maturing in each year as
  a share of GDP. Or a single number, the average maturity in years,
  which is a rough guide and gives a warning. With `horizon = 1` a
  single value could mean either. A value below 1 and no larger than
  `debt` is then read as the share of GDP maturing, with a message; a
  value of 1 or more and larger than `debt` as an average maturity;
  anything else is an error. Use `share_due` to avoid the question.

- primary_balance:

  Numeric scalar or vector of length `horizon`. Primary balance as a
  share of GDP (positive = surplus).

- horizon:

  Integer scalar. Projection horizon in years. Default `5`.

- gdp_growth:

  Numeric scalar or vector of length `horizon`. Nominal GDP growth rate.
  If `NULL` (default), GDP is assumed not to grow.

- share_due:

  Numeric scalar or vector of length `horizon`, from 0 to 1. Share of
  the debt at the start of each year that falls due within it, given
  instead of `maturity_profile`.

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

## Maturing debt

This is usually the largest part, and the result is only as good as what
you put in. There are three ways to give it, best first:

- `share_due`: the share of the debt that falls due within a year, 0.33
  for a third. Most debt offices publish it. Each year it is applied to
  the debt at the end of the year before, divided by \\1 + g_t\\ like
  the interest. If all debt falls due every year, financing needs equal
  the debt at the end of the year in
  [`dk_project()`](https://charlescoverdale.github.io/debtkit/reference/dk_project.md).

- `maturity_profile` with one number for each year: the debt that falls
  due, as a share of that year's GDP. A profile of today's debt leaves
  out what is borrowed from now on and falls due before the horizon,
  short bills above all, so later years come out too low.

- `maturity_profile` with a single number: the average maturity in
  years. The function then takes one over that number as `share_due`,
  and gives a warning, because an average does not say how much falls
  due soon. If the debt falls due in equal amounts over N years, its
  average maturity is M = (N + 1) / 2 and the right share is 1 / (2M -
  1), about half of 1 / M. With many short bills the error goes the
  other way: US marketable debt had an average maturity of 5.9 years on
  30 September 2025, which gives 17 per cent, and 33 per cent of it fell
  due within a year (US Treasury, Monthly Statement of the Public Debt,
  table 3).

Bills that are rolled over several times in a year count once.

## Growth

Without `gdp_growth`, GDP is assumed not to grow (\\g = 0\\). If GDP
does grow, that overstates interest, and by more each year, so a message
says so.

## References

International Monetary Fund (2013). *Staff Guidance Note for Public Debt
Sustainability Analysis in Market-Access Countries*. IMF Policy Paper.
[doi:10.5089/9781498341844.007](https://doi.org/10.5089/9781498341844.007)

## Examples

``` r
# A quarter of the debt falls due within a year
dk_gfn(debt = 0.90, interest_rate = 0.03, share_due = 0.25,
       primary_balance = -0.02, gdp_growth = 0.04)
#> 
#> ── Gross Financing Needs (% of GDP) 
#> 
#>   Year      Deficit   Interest   Maturing        GFN 
#> ---------------------------------------------------- 
#>   1            2.0%       2.6%      21.6%      26.2%
#>   2            2.0%       2.6%      21.9%      26.5%
#>   3            2.0%       2.7%      22.2%      26.8%
#>   4            2.0%       2.7%      22.4%      27.1%
#>   5            2.0%       2.7%      22.7%      27.4%

# The debt that falls due in each year, as a share of GDP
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
