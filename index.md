# debtkit

**Analyse whether a government’s debt is on a sustainable path, with
simple versions of the methods that the IMF and European Commission
use.**

## Why debt sustainability analysis?

Every government borrows money. The central question in public finance
is whether a government can keep servicing that debt, or whether the
debt ratio will spiral upward until something breaks. France, for
example, owed 116 per cent of a year’s GDP at the end of 2025, up from
67 per cent in 2004. Can that go on?

Debt sustainability analysis (DSA) is the standard framework for
answering this question. The IMF, the European Commission, finance
ministries and central banks all use it. The core idea is simple. Next
year’s debt-to-GDP ratio depends on four things: this year’s debt, the
interest rate on that debt, how fast the economy is growing, and whether
the government is running a surplus or deficit before interest payments
(the *primary balance*). When the interest rate is above GDP growth, the
debt ratio rises unless the government runs a primary surplus. When
growth is above the interest rate, it can fall even with a small primary
deficit.

What makes it hard is that nobody knows three of those four numbers for
the years ahead, and they move together: a recession cuts growth and
opens a deficit at the same time. So one projection is not enough. A
full DSA also asks what drove debt in the past, how wide the range of
outcomes is, what happens if things go wrong, and how much the budget
would have to change. All of these are well-established methods, but
tedious to code from scratch. `debtkit` packages them into R functions
with charts, so you can go from raw fiscal data to an assessment in a
few lines of code.

## How is this different from what already exists?

``` r

# Without debtkit: one path, and none of the questions that follow from it
debt <- 1.155
for (year in 1:10) {
  debt[year + 1] <- debt[year] * (1 + 0.019) / (1 + 0.028) + 0.030
}

# With debtkit
dk_project(debt = 1.155, interest_rate = 0.019, gdp_growth = 0.028,
           primary_balance = -0.030, horizon = 10)
```

A search of CRAN in December 2026 found no other package for debt
sustainability analysis. Outside R there are:

- The IMF has a [public
  template](https://www.imf.org/en/publications/dsa/sovereign-risk-and-debt-sustainability-analysis-for-market-access-countries)
  for its own framework. Use it if you need the IMF’s result: `debtkit`
  has simpler versions of the tests in the IMF’s 2013 guidance, and
  nothing from the framework that replaced it in 2022
- [eu-debt-sustainability-analysis](https://github.com/lennardwelslau/eu-debt-sustainability-analysis)
  (Python) replicates the European Commission’s model for EU countries.
  Use it for questions about the EU’s fiscal rules

`debtkit` works for any country and any numbers: a forecast, a scenario
or a textbook exercise. Each step is one function.

## Installation

``` r

install.packages("debtkit")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/debtkit")
```

This page describes the development version, and some results differ
from the version on CRAN: see the [change
log](https://charlescoverdale.github.io/debtkit/news/).

## Examples

### 1. Where is the debt ratio heading?

If you know the numbers (from a budget document, a news article or a
textbook exercise), just type them. All are decimals, so 1.155 is 115.5
per cent of GDP:

| Input | What it is | France |
|----|----|----|
| `debt` | Debt as a share of GDP | 1.155 at the end of 2025 |
| `interest_rate` | Average interest rate the government pays on its debt | 0.019 in 2025 |
| `gdp_growth` | Growth of GDP in current prices, so including inflation | 0.028 a year, the IMF’s forecast for 2026 to 2031 |
| `primary_balance` | Revenue minus spending other than interest. Negative is a deficit | -0.030 in 2025 |

``` r

library(debtkit)

proj <- dk_project(debt = 1.155, interest_rate = 0.019, gdp_growth = 0.028,
                   primary_balance = -0.030, horizon = 10)
proj
#> 
#> -- Debt Sustainability Projection ----------------------------------------------
#> * Horizon: 10 years
#> * Initial debt/GDP: 115.5%
#> * Terminal debt/GDP: 134.6%
#> * Change: 19.1 pp
#> * Debt-stabilising primary balance at initial debt: -1%
#> * Debt-stabilising primary balance at terminal debt: -1.2%
```

If nothing changes, debt reaches 135 per cent of GDP in ten years, even
though growth is above the interest rate. To hold it where it is, the
deficit before interest could be no more than about 1 per cent of GDP,
not 3.

### 2. What drove debt changes in the past?

The IMF’s [World Economic
Outlook](https://data.imf.org/en/datasets/IMF.RES:WEO) has all you need
for most countries, with forecasts. The
[readimf](https://CRAN.R-project.org/package=readimf) package downloads
it:

``` r

codes <- c("GGXWDG_NGDP",   # gross debt, % of GDP
           "NGDP",          # GDP in current prices
           "GGXONLB_NGDP",  # primary balance, % of GDP
           "GGXCNL_NGDP")   # balance including interest, % of GDP
weo <- xtabs(value ~ period + indicator,
             readimf::imf_weo(codes, country = "FRA", start = 2003, end = 2031))
n <- nrow(weo)

growth <- weo[-1, "NGDP"] / weo[-n, "NGDP"] - 1
interest <- weo[-1, "GGXONLB_NGDP"] - weo[-1, "GGXCNL_NGDP"]
france <- data.frame(
  year            = 2004:2031,
  debt            = weo[-1, "GGXWDG_NGDP"] / 100,
  interest_rate   = interest * (1 + growth) / weo[-n, "GGXWDG_NGDP"],
  gdp_growth      = growth,
  primary_balance = weo[-1, "GGXONLB_NGDP"] / 100
)
past   <- france[france$year <= 2025, ]
future <- france[france$year > 2025, ]
```

[`dk_decompose()`](https://charlescoverdale.github.io/debtkit/reference/dk_decompose.md)
splits each year’s change in debt into four parts: interest costs
pushing debt up, GDP growth pulling it down, the primary balance, and a
remainder (the *stock-flow adjustment*, SFA in the chart: asset sales,
bank rescues, revisions).

``` r

decomp <- dk_decompose(past$debt, past$interest_rate, past$gdp_growth,
                       past$primary_balance, years = past$year)
decomp
#> 
#> -- Debt Decomposition ----------------------------------------------------------
#> * Periods: 21 (2005–2025)
#> * Cumulative change: 48.7 pp
#> *  Interest effect: 42.5 pp
#> *  Growth effect: -52.7 pp
#> *  Primary balance: 56.9 pp
#> *  Stock-flow adj.: 1.9 pp

plot(decomp)
```

![Stacked bars of yearly changes in French government debt from 2005 to
2025, in points of GDP. The largest increases are in 2009 and 2020, when
the primary deficit was large and the economy shrank. In other years
growth pulls debt down and interest and deficits push it
up.](reference/figures/README-decompose-1.png)

Interest is not the reason French debt went up: growth took off more
than interest added. The reason is the primary balance, which was in
deficit in every one of these years and added 57 points.

### 3. How wide is the range of possible outcomes?

Now use the IMF’s own forecasts for 2026 to 2031 as the baseline. They
have the primary deficit falling from 3.0 per cent of GDP in 2025 to 0.2
in 2031.
[`dk_estimate_shocks()`](https://charlescoverdale.github.io/debtkit/reference/dk_estimate_shocks.md)
measures how growth, interest rates and the budget have varied together
in the past, and how far a shock carries over to the next year.
[`dk_fan_chart()`](https://charlescoverdale.github.io/debtkit/reference/dk_fan_chart.md)
then simulates thousands of futures.

``` r

shocks <- dk_estimate_shocks(past$gdp_growth, past$interest_rate, past$primary_balance)

fan <- dk_fan_chart(debt = tail(past$debt, 1), interest_rate = future$interest_rate,
                    gdp_growth = future$gdp_growth,
                    primary_balance = future$primary_balance,
                    shocks = shocks, horizon = 6, n_sim = 5000, seed = 1)
fan
#> 
#> -- Stochastic Debt Fan Chart ---------------------------------------------------
#> * Simulations: 5000
#> * Horizon: 6 years
#> * Initial debt: 115.5% of GDP
#> * Baseline terminal debt: 123.6% of GDP
#> * Median terminal debt: 123.8% of GDP
#> * Probability debt exceeds thresholds at horizon:
#>     60% of GDP: 100%
#>     90% of GDP: 100%
#>     120% of GDP: 66.5%

plot(fan)
```

![Fan chart of French government debt from 2025 to 2031. The baseline
rises from 116 to about 124 per cent of GDP. The band holding 80 per
cent of the simulated paths widens every
year.](reference/figures/README-fan-1.png)

The baseline matches the debt the IMF itself forecasts for each year to
within a twentieth of a point of GDP. The fan is what a single line
hides. In year 6, which is 2031, four out of five of the simulated paths
are between 113 and 135 per cent of GDP, and one in five is outside that
range. The real range is wider still, because the simulation treats what
it measured in 22 years of data as exact.

### 4. What if things go wrong?

[`dk_stress_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_stress_test.md)
runs six bad scenarios, simpler than the IMF’s own but based on them:

``` r

dk_stress_test(debt = tail(past$debt, 1), interest_rate = future$interest_rate[1:5],
               gdp_growth = future$gdp_growth[1:5],
               primary_balance = future$primary_balance[1:5])
#> 
#> -- IMF-Style Stress Test Scenarios ---------------------------------------------
#> * Horizon: 5 years
#> * Initial debt/GDP: 115.5%
#> 
#> Terminal debt/GDP by scenario:
#> 
#>  Scenario               Terminal Diff  
#>  Baseline               123.2%   0 pp  
#>  Growth shock           125.5%   2.3 pp
#>  Interest rate shock    135.3%   12 pp 
#>  Exchange rate shock    123.2%   0 pp  
#>  Primary balance shock  125.2%   2 pp  
#>  Combined shock         130.3%   7.1 pp
#>  Contingent liabilities 133.1%   9.9 pp
#> 
#> The exchange rate shock has no effect because fx_share is 0.
```

The worst for France is an interest rate two points higher than forecast
on all its debt: 12 points more debt after five years. That is a severe
test, because a rise in market rates only reaches the average rate as
old bonds are replaced.

### 5. How much fiscal adjustment is needed?

The European Commission has two answers. S1 is the adjustment needed to
bring debt down to 60 per cent of GDP by a set year: 2070 in its [latest
report](https://economy-finance.ec.europa.eu/publications/debt-sustainability-monitor-2025_en),
20 years from now here unless you change it. A nearer date asks for
more. S2 is the adjustment needed to stabilise debt for good, including
the future cost of ageing if you give one. Both assume the interest rate
and growth stay put, here at the IMF’s forecast for 2031. The budget
balance should leave out the effects of the business cycle; this example
uses the actual balance for 2025.

``` r

last <- tail(future, 1)
dk_sustainability_gap(debt = tail(past$debt, 1),
                      structural_balance = tail(past$primary_balance, 1),
                      gdp_growth = last$gdp_growth, interest_rate = last$interest_rate)
#> 
#> -- Sustainability Gap Indicators -----------------------------------------------
#> * Current debt/GDP: 115.5%
#> * Current structural PB: -3%
#> * Interest rate: 3.1%
#> * GDP growth: 2.9%
#> 
#> -- S1 Indicator --
#> 
#> * Required PB adjustment: 5.9 pp
#> * Required structural PB: 2.9%
#> * Target debt/GDP: 60% in 20 years
#>   Risk: MEDIUM
#> 
#> -- S2 Indicator --
#> 
#> * Required PB adjustment: 3.2 pp
#> * Ageing costs: 0 pp
#>   Risk: MEDIUM
```

By the Commission’s scale, a gap below 2 points is low risk and one
above 6 is high, so S1 is close to the top of the middle band. With its
own target year of 2070, S1 would be 4.4 points.

Has France done this before?
[`dk_bohn_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_bohn_test.md)
runs Bohn’s (1998) check of whether a government raises its primary
balance when debt goes up:

``` r

dk_bohn_test(primary_balance = past$primary_balance[-1],
             debt = head(past$debt, -1), robust_se = TRUE)
#> 
#> -- Bohn Fiscal Reaction Function -----------------------------------------------
#> * Method: ols (HAC)
#> * Observations: 21
#> * rho = -0.0423 (SE = 0.0209, p = 0.0579)
#> x No evidence of a stabilising response: rho <= 0. This is not proof that debt
#>   is unsustainable.
#> ! 21 observations are few for this test. See `?dk_bohn_test` for how often it
#>   is wrong.
```

Not in these years: after years of higher debt, the primary balance was
worse, not better. With 21 observations and two large crises among them,
treat that as a description, not a verdict.

## Functions

### Look ahead

| Function | What it does |
|----|----|
| [`dk_project()`](https://charlescoverdale.github.io/debtkit/reference/dk_project.md) | Projects the debt ratio from the four inputs, and gives the primary balance that would stabilise it |
| [`dk_compare()`](https://charlescoverdale.github.io/debtkit/reference/dk_compare.md) | Puts several projections side by side |
| [`dk_gfn()`](https://charlescoverdale.github.io/debtkit/reference/dk_gfn.md) | Projects how much the government has to borrow each year: the deficit, interest and maturing debt. You give the share of the debt that falls due within a year |
| [`dk_rg()`](https://charlescoverdale.github.io/debtkit/reference/dk_rg.md) | The gap between the interest rate and growth, and the primary balance that stabilises debt |

### Look back

| Function | What it does |
|----|----|
| [`dk_decompose()`](https://charlescoverdale.github.io/debtkit/reference/dk_decompose.md) | Splits past changes in debt into interest, growth, the primary balance and a remainder |
| [`dk_bohn_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_bohn_test.md) | Bohn’s test of whether the primary balance responds to debt: one line, a curve or a moving window |

### Judge the risks

| Function | What it does |
|----|----|
| [`dk_estimate_shocks()`](https://charlescoverdale.github.io/debtkit/reference/dk_estimate_shocks.md) | Measures how growth, interest rates and the primary balance have varied together |
| [`dk_fan_chart()`](https://charlescoverdale.github.io/debtkit/reference/dk_fan_chart.md) | Simulates many paths from those shocks, with the chance of passing 60, 90 and 120 per cent of GDP |
| [`dk_stress_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_stress_test.md) | Six scenarios based on the IMF’s, with fixed shocks or shocks sized from past data |
| [`dk_heat_map()`](https://charlescoverdale.github.io/debtkit/reference/dk_heat_map.md) | Rates debt and financing needs as low, medium or high against the IMF’s 2013 benchmarks |
| [`dk_sustainability_gap()`](https://charlescoverdale.github.io/debtkit/reference/dk_sustainability_gap.md) | The European Commission’s S1 and S2: the change in the budget needed |

### Data to practise on

| Function | What it does |
|----|----|
| [`dk_sample_data()`](https://charlescoverdale.github.io/debtkit/reference/dk_sample_data.md) | Two invented histories, one with moderate and one with high debt |

### Good to know

- Everything is a decimal: 0.04 is 4 per cent. Typing 4 gives a warning,
  or an error where nothing above 1 makes sense
- Use nominal GDP growth with a nominal interest rate. Real growth
  leaves out inflation and makes debt look worse. With debt of 90 per
  cent of GDP, a 3 per cent interest rate, 1 per cent real growth, 2 per
  cent inflation and a balanced primary budget, debt after ten years is
  89.8 per cent of GDP with nominal growth and 109.5 with real growth
- The interest rate is the average on all existing debt, not today’s
  market rate. Divide interest payments by last year’s debt
- Any input can be one number for every year or one per year
- [`plot()`](https://rdrr.io/r/graphics/plot.default.html) works on
  everything except the heat map, the shocks, the sustainability gaps
  and
  [`dk_rg()`](https://charlescoverdale.github.io/debtkit/reference/dk_rg.md)

## Academic references

- Blanchard, O.J. (1990). “Suggestions for a New Set of Fiscal
  Indicators.” *OECD Economics Department Working Papers*, No. 79.
  [doi:10.1787/435618162862](https://doi.org/10.1787/435618162862).
  Simple indicators of whether a government’s budget can go on as it is
- Bohn, H. (1998). “The Behavior of U.S. Public Debt and Deficits.”
  *Quarterly Journal of Economics*, 113(3), 949-963.
  [doi:10.1162/003355398555793](https://doi.org/10.1162/003355398555793).
  The regression in
  [`dk_bohn_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_bohn_test.md),
  applied to the United States
- Celasun, O., Debrun, X. and Ostry, J.D. (2006). “Primary Surplus
  Behavior and Risks to Fiscal Sustainability in Emerging Market
  Countries: A ‘Fan-Chart’ Approach.” *IMF Staff Papers*, 53(3),
  401-425. [doi:10.2307/30035919](https://doi.org/10.2307/30035919). Fan
  charts for debt, simulated from how growth, interest rates and the
  budget have behaved
- International Monetary Fund (2013). *Staff Guidance Note for Public
  Debt Sustainability Analysis in Market-Access Countries*. Policy
  Paper.
  [doi:10.5089/9781498341844.007](https://doi.org/10.5089/9781498341844.007).
  The benchmarks and stress tests that `debtkit` simplifies

The help pages name the source of each method, including the European
Commission’s reports behind S1 and S2.

## Related packages

| Package | What it adds |
|----|----|
| [readimf](https://github.com/charlescoverdale/readimf) | The IMF’s data, used above |
| [obr](https://github.com/charlescoverdale/obr) | Forecasts and past data for the UK from the Office for Budget Responsibility |
| [ons](https://github.com/charlescoverdale/ons) | UK official statistics, including GDP and public sector debt |
| [fred](https://github.com/charlescoverdale/fred) | US and international series from the Federal Reserve Bank of St. Louis |
| [yieldcurves](https://github.com/charlescoverdale/yieldcurves) | What bond markets expect interest rates to be |
| [inflationkit](https://github.com/charlescoverdale/inflationkit) | Analysis of inflation |

### Where to find fiscal data

| Source | Coverage | Series you need | Package |
|----|----|----|----|
| IMF World Economic Outlook | Most countries, with forecasts | `GGXWDG_NGDP`, `NGDP`, `GGXONLB_NGDP`, `GGXCNL_NGDP` | [readimf](https://CRAN.R-project.org/package=readimf) |
| OECD Economic Outlook | OECD members and others, with forecasts | `GGFLQ`, `GDP`, `NLGXQ`, `NLGQ` | Download from [data-explorer.oecd.org](https://data-explorer.oecd.org/) |
| Eurostat | EU members | `gov_10dd_edpt1`, `nama_10_gdp` in current prices | [eurostat](https://CRAN.R-project.org/package=eurostat) |
| FRED | United States | `FYPUGDA188S`, `GDPA`, `FYFSGDA188S` (see below) | [fred](https://CRAN.R-project.org/package=fred) |
| World Bank | Central government only, with debt for about 35 to 55 countries a year | `GC.DOD.TOTL.GD.ZS`, `NY.GDP.MKTP.CN`, `GC.NLD.TOTL.GD.ZS`, `GC.XPN.INTP.CN` | [WDI](https://CRAN.R-project.org/package=WDI) |

`FYFSGDA188S` is the US federal balance including interest. For the
primary balance, add net interest from Table 3.1 of the budget’s
[Historical
Tables](https://www.whitehouse.gov/omb/information-resources/budget/historical-tables/).
`FYOIGDA188S` on FRED will not do: it is net interest up to 2014, and
from 2015 includes what the government pays to its own accounts.

## Licence

MIT. The French figures are from the International Monetary Fund’s World
Economic Outlook database, downloaded on 29 December 2026.

Please report problems at [GitHub
Issues](https://github.com/charlescoverdale/debtkit/issues).

## Keywords

debt sustainability, public debt, government debt, fiscal policy,
primary balance, interest-growth differential, sovereign risk, fan
chart, stress test, fiscal reaction function, macroeconomics, IMF
