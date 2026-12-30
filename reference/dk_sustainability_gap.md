# S1 and S2 Sustainability Gap Indicators

Computes the S1 and S2 fiscal sustainability gap indicators used by the
European Commission to assess the size of the permanent budgetary
adjustment required to ensure debt sustainability.

## Usage

``` r
dk_sustainability_gap(
  debt,
  structural_balance,
  gdp_growth,
  interest_rate,
  ageing_costs = 0,
  target_debt = 0.6,
  target_year = 20,
  indicator = c("both", "S1", "S2")
)
```

## Arguments

- debt:

  Numeric scalar. Current debt-to-GDP ratio.

- structural_balance:

  Numeric scalar. Current structural primary balance as a share of GDP
  (positive = surplus).

- gdp_growth:

  Numeric scalar. GDP growth rate, real or nominal.

- interest_rate:

  Numeric scalar. Interest rate on government debt: real if `gdp_growth`
  is real, nominal if it is nominal. Real rates give the same answer as
  nominal ones with the same inflation in both.

- ageing_costs:

  Numeric scalar. Projected increase in age-related expenditure as
  percentage points of GDP. Default `0`.

- target_debt:

  Numeric scalar. Target debt-to-GDP ratio for S1. Default `0.60`.

- target_year:

  Integer scalar. Number of years to reach the target debt ratio.
  Default `20`.

- indicator:

  Character. Which indicator to compute: `"S1"`, `"S2"`, or `"both"`
  (default).

## Value

An S3 object of class `dk_sgap` containing:

- S1:

  The S1 sustainability gap (or `NA` if not requested).

- S2:

  The S2 sustainability gap (or `NA` if not requested).

- risk_S1:

  Risk classification for S1: `"low"`, `"medium"`, or `"high"`.

- risk_S2:

  Risk classification for S2: `"low"`, `"medium"`, or `"high"`.

- required_pb:

  The structural primary balance needed to reach the target, after
  paying for ageing costs.

- current_pb:

  The current structural primary balance.

- inputs:

  A list storing all input parameters.

## Details

**S1** measures the permanent adjustment in the structural primary
balance needed to bring the debt-to-GDP ratio to `target_debt` in
`target_year` years, taking into account projected increases in
age-related expenditure. The adjustment is made in full in the first
year, as in the Commission's Debt Sustainability Monitor 2025. That
report aims for 60 per cent of GDP in 2070, and the 2012 one aimed for
2030 with an adjustment phased in up to 2020. The default here is 20
years. When debt is above the target, a nearer date makes S1 larger, and
its rating stricter, than the Commission's own.

**S2** measures the permanent adjustment needed to stabilise the
debt-to-GDP ratio over an infinite horizon, including the cost of future
increases in age-related spending. It is defined only if the interest
rate is above growth: otherwise debt can be rolled over for ever and the
infinite sum behind it does not converge (Annex 8.1 of the 2012 report).
You get the balance that stabilises debt all the same, with a warning.

**Ageing costs** enter both indicators as the average increase in
spending over the period, weighted by the accumulated interest-growth
factor (equations 4 and 8 in Annex 8.1 of the 2012 report). Both assume
that spending rises by `ageing_costs` at once and stays there, so the
average is `ageing_costs` itself. If the increase builds up in a
straight line over `target_year` years, use about half of it for S1. S2
looks at all future years, so there use the average with later years
counted for less: `0.9` of the full increase if it takes 20 years to
build up and the interest rate is a point above growth.

**Risk ratings** use the Commission's current thresholds, which are the
same for both: low below 2, medium from 2 to 6 and high above 6
percentage points of GDP (Debt Sustainability Monitor 2025, pages 58 and
63 and Annex A6). The 2012 report had 0 and 3 for S1, made for the
phased adjustment.

## References

European Commission (2012). *Fiscal Sustainability Report 2012*.
European Economy 8/2012, Directorate-General for Economic and Financial
Affairs.
<https://ec.europa.eu/economy_finance/publications/european_economy/2012/fiscal-sustainability-report_en.htm>

European Commission (2026). *Debt Sustainability Monitor 2025*. European
Economy Institutional Paper 332.
<https://economy-finance.ec.europa.eu/publications/debt-sustainability-monitor-2025_en>

## Examples

``` r
dk_sustainability_gap(
  debt = 0.90,
  structural_balance = -0.01,
  gdp_growth = 0.015,
  interest_rate = 0.025,
  ageing_costs = 0.02
)
#> 
#> ── Sustainability Gap Indicators ───────────────────────────────────────────────
#> • Current debt/GDP: 90%
#> • Current structural PB: -1%
#> • Interest rate: 2.5%
#> • GDP growth: 1.5%
#> 
#> 
#> ── S1 Indicator ──
#> 
#> • Required PB adjustment: 5.3 pp
#> • Required structural PB: 2.3%
#> • Target debt/GDP: 60% in 20 years
#>   Risk: MEDIUM
#> 
#> 
#> ── S2 Indicator ──
#> 
#> • Required PB adjustment: 3.9 pp
#> • Ageing costs: 2 pp
#>   Risk: MEDIUM
```
