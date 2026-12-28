# Decompose Historical Debt Changes

Breaks down observed year-on-year changes in the debt-to-GDP ratio into
four components:

## Usage

``` r
dk_decompose(debt, interest_rate, gdp_growth, primary_balance, years = NULL)
```

## Arguments

- debt:

  Numeric vector of historical debt-to-GDP ratios.

- interest_rate:

  Numeric vector of effective interest rates on government debt. Must be
  the same length as `debt`.

- gdp_growth:

  Numeric vector of nominal GDP growth rates. Must be the same length as
  `debt`.

- primary_balance:

  Numeric vector of primary balance-to-GDP ratios (positive = surplus).
  Must be the same length as `debt`.

- years:

  Optional integer vector of year labels. Must be the same length as
  `debt`, without duplicates or gaps. The data are put in date order
  first. If `NULL` (default), the data must run from oldest to newest,
  and years are numbered sequentially.

## Value

An S3 object of class `dk_decomposition` containing:

- data:

  A `data.frame` with columns `year`, `debt`, `change`,
  `interest_effect`, `growth_effect`, `snowball_effect`,
  `primary_balance_effect`, and `sfa`.

- years:

  The year labels used.

## Details

1.  **Interest effect**: \\r_t / (1 + g_t) \cdot d\_{t-1}\\

2.  **Growth effect**: \\-g_t / (1 + g_t) \cdot d\_{t-1}\\

3.  **Primary balance effect**: \\-pb_t\\

4.  **Stock-flow adjustment (residual)**: actual change minus the sum of
    the three identified components.

This is the split in the European Commission's 2012 report (footnote
55), with interest and growth shown separately. The IMF (2013, Annex I)
starts from the same identity and goes further: it separates inflation
from real growth and shows the effect of the exchange rate. Here
inflation is part of growth, and everything else, such as privatisation
receipts, exchange-rate changes and errors in the data, is in the
stock-flow adjustment.

## References

Blanchard, O.J. (1990). Suggestions for a New Set of Fiscal Indicators.
*OECD Economics Department Working Papers*, No. 79.
[doi:10.1787/435618162862](https://doi.org/10.1787/435618162862)

European Commission (2012). *Fiscal Sustainability Report 2012*.
European Economy 8/2012, Directorate-General for Economic and Financial
Affairs.
<https://ec.europa.eu/economy_finance/publications/european_economy/2012/fiscal-sustainability-report_en.htm>

International Monetary Fund (2013). *Staff Guidance Note for Public Debt
Sustainability Analysis in Market-Access Countries*. IMF Policy Paper.
[doi:10.5089/9781498341844.007](https://doi.org/10.5089/9781498341844.007)

## Examples

``` r
d <- dk_sample_data()
dec <- dk_decompose(
  debt = d$debt,
  interest_rate = d$interest_rate,
  gdp_growth = d$gdp_growth,
  primary_balance = d$primary_balance,
  years = d$years
)
dec
#> 
#> ── Debt Decomposition ──────────────────────────────────────────────────────────
#> • Periods: 19 (2005–2023)
#> • Cumulative change: 24 pp
#> •  Interest effect: 29.8 pp
#> •  Growth effect: -39.5 pp
#> •  Primary balance: 20.9 pp
#> •  Stock-flow adj.: 12.8 pp
plot(dec)
```
