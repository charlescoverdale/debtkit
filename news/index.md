# Changelog

## debtkit (development version)

### Ratings and verdicts removed

These were the package’s own, with no published source.

- [`dk_heat_map()`](https://charlescoverdale.github.io/debtkit/reference/dk_heat_map.md)
  has no `overall` rating, and no longer rates `share_st_debt` or
  `bank_share`. The IMF’s 2013 guidance has no benchmark for either and
  gives no overall rating. The ratings that are left use its benchmarks.

- [`dk_bohn_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_bohn_test.md)
  gives no verdict: the `sustainable` element and the line that said
  “Sustainable” are gone. In 0.1.4 it was `TRUE` whenever `rho` was
  positive with a p-value below 5%. Debt moves slowly and is built from
  past balances, so that test finds a response where there is none: in
  simulations, for 9 to 18% of governments that ignored their debt,
  where 2.5% would be right. `rho`, its standard error and its p-value
  have not changed. The help page says how far to trust them and gives
  the conditions in Bohn (1998) that the function does not test. It used
  to say that robust errors correct for serial correlation, which is not
  so in short samples.

### Plainer about what is the package’s own

- The README, the paper and the slides now say that the combined stress
  test is half the growth shock with half the interest rate shock, a mix
  of the package’s own that ends below some of its parts. The IMF’s
  applies the largest effect of every single shock. They also say that
  the “medium” band of
  [`dk_heat_map()`](https://charlescoverdale.github.io/debtkit/reference/dk_heat_map.md)
  for debt and financing needs is not the IMF’s.

### Bug fixes

These came from an audit of every exported function against independent
calculations and the sources the help pages cite. Projections,
decompositions of data in date order, r minus g, S2 and the default
stress tests were correct.

- The printed “debt-stabilising primary balance at terminal debt” uses
  the interest and growth rates of the last year. It used the averages
  of the whole path. With interest climbing from 1 to 5% and growth of
  3%, it said 0% where holding the debt takes a surplus of 1.9% of GDP.
  Projections with constant rates print the same as before.

- [`dk_decompose()`](https://charlescoverdale.github.io/debtkit/reference/dk_decompose.md)
  and
  [`dk_estimate_shocks()`](https://charlescoverdale.github.io/debtkit/reference/dk_estimate_shocks.md)
  warn when `years` are two or more apart. Each step was read as one
  year, without a word.

- `rlang` is now installed with the package. On a computer without it,
  every error message was replaced by “there is no package called
  ‘rlang’”.

- [`plot()`](https://rdrr.io/r/graphics/plot.default.html) for a
  projection or a set of stress tests no longer starts the axis at zero,
  which pressed the lines together at the top of the chart. Set `ylim`
  for another range.

- [`dk_gfn()`](https://charlescoverdale.github.io/debtkit/reference/dk_gfn.md)
  has a `gdp_growth` argument. It rolled debt forward as a share of GDP
  without growth, so interest was overstated, by more each year.
  **Results change** when you pass `gdp_growth`: with debt of 90% of
  GDP, interest and growth both 5% and a balanced primary budget,
  interest in year 5 was 5.47% of GDP and is now 4.29%, the same as
  [`dk_project()`](https://charlescoverdale.github.io/debtkit/reference/dk_project.md).
  Without `gdp_growth` the numbers are as before, and a message says
  that GDP is assumed not to grow.

- [`dk_gfn()`](https://charlescoverdale.github.io/debtkit/reference/dk_gfn.md)
  has a `share_due` argument: the share of the debt that falls due
  within a year, which most debt offices publish. A single
  `maturity_profile`, the average maturity, still works, but it says
  little about how much falls due soon and now gives a warning. US
  marketable debt had an average maturity of 5.9 years in
  September 2025. That is read as 17% a year, and 33% fell due.
  (`average_maturity`, which was in the development version for a few
  days, is gone.)

- [`dk_gfn()`](https://charlescoverdale.github.io/debtkit/reference/dk_gfn.md)
  with an average maturity applies it to the debt of each year, as a
  share of that year’s GDP. It took the starting debt every year and
  left growth out, which broke the package’s own debt equation.
  **Results change**: with debt of 90% of GDP, growth of 4%, a primary
  deficit of 2% and an average maturity of 7 years, maturing debt was
  12.9% of GDP every year and is now 12.4% in the first year and 13.0%
  in the fifth. When debt falls fast the difference is large: from 120%
  of GDP, with a primary surplus of 4% and an average maturity of 5
  years, financing needs in year 10 were 22.2% and are now 12.7%.

- [`dk_gfn()`](https://charlescoverdale.github.io/debtkit/reference/dk_gfn.md)
  stops when more debt falls due in a year than there is, and when a
  maturity is negative. A profile typed in percentages gave financing
  needs of 1,505% of GDP.

- [`dk_gfn()`](https://charlescoverdale.github.io/debtkit/reference/dk_gfn.md)
  with `horizon = 1` no longer reads a one-year maturity profile as an
  average maturity. **Results change**: 15% of GDP maturing gave 600%
  and now gives 15%, with a message. A value that could mean either is
  an error.

- The
  [`dk_gfn()`](https://charlescoverdale.github.io/debtkit/reference/dk_gfn.md)
  chart stacks a primary surplus below zero and marks the total. A
  surplus of 2% of GDP used to hide 2 points of the interest bar.

- [`dk_heat_map()`](https://charlescoverdale.github.io/debtkit/reference/dk_heat_map.md)
  uses the debt-profile benchmarks in the IMF’s 2013 guidance note
  (Tables 5a and 5b), as its help page said. **Results change**, as
  shares of total debt, medium and high: held by non-residents, 30 and
  45% for advanced economies (was 45 and 65) and 15 and 45% for emerging
  markets (was 30 and 45); in foreign currency, 20 and 60% for emerging
  markets (was 30 and 45); yearly change in the short-term share, high
  at 1.5 points for advanced economies (was 2). An emerging market with
  half its debt in foreign currency was high and is now medium. The IMF
  has no foreign-currency benchmark for advanced economies, so that
  indicator is shown as not rated (was 15 and 25%).

- [`dk_heat_map()`](https://charlescoverdale.github.io/debtkit/reference/dk_heat_map.md)
  stops when `debt_profile` has no names. It ignored the list. The help
  page now says that `change_st_debt` is a change in the share of total
  debt.

- [`dk_bohn_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_bohn_test.md)
  gives a clear error when a control variable is named `debt`, `debt2`
  or `pb`.

- `dk_bohn_test(method = "quadratic")` also gives the response of the
  primary balance at the latest debt level, `rho + 2 * rho2 * d`, with a
  delta-method standard error. It gave `rho` alone, the response at zero
  debt, and could print “Sustainable” when the response was negative at
  every debt level in the data. With debt of 80 to 140% of GDP, `rho` =
  0.30 and `rho2` = -0.25, the response at the latest debt is -0.40. New
  fields: `response`, `response_se`, `response_pvalue` and
  `response_debt`. The plot shows this response too, and the help page
  now says that it is zero at `turning_point`, where the primary balance
  peaks.

- `dk_bohn_test(method = "rolling")` uses `robust_se = TRUE`, which it
  ignored without a warning. **Results change**: in one simulated
  example the standard error was 0.0349 and is now 0.0376.

- The rolling 95% band uses the t distribution, as the p-values do, not
  1.96. **Results change**: with a window of 10 the band covered the
  true value 92% of the time and now does so 95% of the time.

- [`plot()`](https://rdrr.io/r/graphics/plot.default.html) for a Bohn
  test with `robust_se = TRUE` draws the interval from the robust
  standard error it prints. It drew the ordinary one, which could
  exclude zero when the printed p-value was above 5%.

- [`dk_bohn_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_bohn_test.md)
  reports the observations used when `controls` has missing values, and
  no longer fails with `robust_se = TRUE`. Debt that does not vary gives
  a clear error.

- [`dk_compare()`](https://charlescoverdale.github.io/debtkit/reference/dk_compare.md)
  lines scenarios up on their own calendar years. It gave every scenario
  the years of the first. **Results change** when start dates differ: a
  scenario starting at 80% in 2026 was shown at 80% in 2024. Years a
  scenario does not cover are `NA`. Projections with and without a
  `date` cannot be mixed, and two scenarios with the same name are an
  error; the first used to be dropped and a terminal value of 0
  returned.

- [`dk_fan_chart()`](https://charlescoverdale.github.io/debtkit/reference/dk_fan_chart.md)
  lets shocks persist as the estimated VAR says they do.
  [`dk_estimate_shocks()`](https://charlescoverdale.github.io/debtkit/reference/dk_estimate_shocks.md)
  with `method = "var"` or `"bootstrap"` measures how far a shock
  carries over to the next year, and the fan chart ignored it and drew
  each year afresh. **Results change**: bands are wider when shocks
  persist. For simulated data with persistence of 0.6 to 0.85, the 10 to
  90% band after 10 years was 84 to 96% of GDP and is now 76 to 107%.
  For the built-in sample data, as in the README of version 0.1.4, the
  probability of debt above 120% of GDP goes from 13.7% to 16.4%
  (200,000 simulations). This follows Celasun, Debrun and Ostry (2006).
  Bands are the same as before for a VAR without persistence,
  `method = "normal"` and `shock_vcov`. A VAR whose shocks grow over
  time gives a warning.

- [`dk_fan_chart()`](https://charlescoverdale.github.io/debtkit/reference/dk_fan_chart.md)
  accepts a shock with zero variance in `shock_vcov`, and says what is
  wrong with an invalid matrix, such as one that is not symmetric.

- [`dk_estimate_shocks()`](https://charlescoverdale.github.io/debtkit/reference/dk_estimate_shocks.md)
  stops with an explanation when a VAR has too few years (it needs 6) or
  a constant series. Five years gave infinite variances. `years`, which
  was unused, now puts the series in date order.

- [`dk_sustainability_gap()`](https://charlescoverdale.github.io/debtkit/reference/dk_sustainability_gap.md)
  cites the source of its risk ratings: 2 and 6 points of GDP for both
  S1 and S2, in the Commission’s Debt Sustainability Monitor 2025. These
  are the thresholds in version 0.1.4. For a few days in December 2026
  the development version rated S1 with 0 and 3, which the 2012 report
  used for an adjustment phased in over years. The help page also said
  that the Commission phases the adjustment in. It no longer does.

- [`dk_sustainability_gap()`](https://charlescoverdale.github.io/debtkit/reference/dk_sustainability_gap.md)
  counts `ageing_costs` in full in S1, as in S2. It counted half,
  without saying so. The Commission uses the same path of costs in both
  indicators, and the path assumed here is a step up at once. **Results
  change** when `ageing_costs` is not zero: in the README example of
  version 0.1.4, S1 was 4.3 points and is now 5.3 points. For costs that
  build up gradually, use about half of the final increase for S1.

- [`dk_sustainability_gap()`](https://charlescoverdale.github.io/debtkit/reference/dk_sustainability_gap.md)
  stops when `gdp_growth` is -1 or less, instead of returning `NaN` or
  `Inf`.

- [`dk_stress_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_stress_test.md)
  stops when `fx_share` is outside 0 to 1, and warns when
  `exchange_shock` (3 or more) or `contingent_shock` (1 or more) looks
  like a percentage. A bank rescue typed as 10, for 10% of GDP, took
  debt to more than 1,000% of GDP in silence.

- The help page of
  [`dk_fan_chart()`](https://charlescoverdale.github.io/debtkit/reference/dk_fan_chart.md)
  says that the bands take the estimated shocks as exact, so the true
  range is wider.

- [`dk_stress_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_stress_test.md)
  treats `growth_shock` and `pb_shock` as the size of a reduction,
  whatever their sign, as their help described. **Results change** for
  positive values: a growth shock entered as 0.01 raised growth, and
  terminal debt was 87.6% of GDP against a baseline of 89.4%. It is now
  91.2%, the same as for -0.01.

- [`print()`](https://rdrr.io/r/base/print.html) for a projection gives
  the debt-stabilising primary balance at initial debt and at terminal
  debt, and labels both. It printed only the second, unlabelled: for
  debt going from 50 to 145% of GDP it showed 5.7%, where holding debt
  at its current level takes 2.0%.

- [`dk_decompose()`](https://charlescoverdale.github.io/debtkit/reference/dk_decompose.md)
  puts the data in date order when `years` is given, and stops on
  duplicate years. **Results change** for data given newest first, which
  was decomposed backwards: a rise in debt of 24 points was reported as
  a fall of 24.

- [`dk_estimate_shocks()`](https://charlescoverdale.github.io/debtkit/reference/dk_estimate_shocks.md)
  help asks for growth on the same basis as the interest rate, nominal
  or real. It asked for real growth even with a nominal rate.

- [`plot()`](https://rdrr.io/r/graphics/plot.default.html) methods take
  `main`, `xlab`, `ylab`, `xlim`, `ylim` and the other settings of
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html). They failed
  with “matched by multiple actual arguments”.

A second reading, with every argument tried on wrong and unusual input:

- Every function warns when a rate or a balance of 1 or more, or debt of
  10 or more, looks like a percentage. `interest_rate = 4` for 4% gave
  impossible results without a word.

- [`dk_decompose()`](https://charlescoverdale.github.io/debtkit/reference/dk_decompose.md)
  and
  [`dk_estimate_shocks()`](https://charlescoverdale.github.io/debtkit/reference/dk_estimate_shocks.md)
  stop when `years` has a gap or a missing value. A change over several
  years was treated as the change in one.

- [`dk_fan_chart()`](https://charlescoverdale.github.io/debtkit/reference/dk_fan_chart.md)
  with `method = "bootstrap"` shocks scales the residuals up for the
  coefficients estimated. **Results change**: bands were too narrow, by
  about a tenth with 20 years of data.

- [`dk_fan_chart()`](https://charlescoverdale.github.io/debtkit/reference/dk_fan_chart.md)
  warns when it has neither `shocks` nor `shock_vcov`. Every path was
  the baseline, and the chart looked certain. Confidence levels are
  sorted and used once each. The chart is in per cent of GDP, and its
  legend names each band in the shade it is drawn in, and only the lines
  that are drawn.

- [`dk_heat_map()`](https://charlescoverdale.github.io/debtkit/reference/dk_heat_map.md)
  rates a value exactly on the upper benchmark as medium, as the IMF
  does. **Results change** for such values, for example debt of 85% of
  GDP in an advanced economy. The help page gives the benchmarks.

- [`dk_sustainability_gap()`](https://charlescoverdale.github.io/debtkit/reference/dk_sustainability_gap.md)
  warns that S2 has no meaning when the interest rate is not above
  growth. The value then is the adjustment that keeps debt at its
  current ratio.

- [`dk_stress_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_stress_test.md)
  says when the exchange rate test does nothing because `fx_share` is 0,
  which is the default.

- `dk_bohn_test(method = "rolling")` needs a window at least one longer
  than the number of coefficients.

- Growth of -100% or less is an error in every function.

- Chart legends move to the corner where they hide least.

### Documentation

- The package description and titles no longer say that the package
  follows the IMF’s 2022 framework, or that it runs the IMF’s own stress
  tests. It has simple versions of the 2013 ones.

- README: the US row pointed to an interest series on FRED
  (`FYOIGDA188S`) that is net interest only up to 2014. From 2015 it is
  gross interest, about USD 250bn a year more in 2025. It now points to
  the budget’s own tables. The World Bank’s debt series covers about 35
  to 55 countries a year, not

  200. The README is now built by running its code.

- The draft paper and slides in the source repository have been
  rewritten. The US example used the yield on UK government bonds as the
  American interest rate and a guess of 2.5% of GDP for interest
  payments. It also described the response of the primary balance to
  debt since 2004 as positive, when its own data gave a negative one.

- README: the data sources give nominal GDP, not real growth, to go with
  a nominal interest rate. With a 3% rate, 1% real growth and 2%
  inflation, real growth puts debt of 90% of GDP at 109.5% after 10
  years, against 89.8% with nominal growth. The worked example used a
  function that does not exist and now uses `readimf`. The US row gives
  the series needed for a primary balance. Only projections and
  decompositions have a
  [`summary()`](https://rdrr.io/r/base/summary.html) method. The
  European Commission reference is the 2012 report that the package
  follows.

- [`dk_stress_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_stress_test.md)
  help and README describe the scenarios as based on the IMF’s, not as
  the IMF’s own. The combined shock uses half of two shocks, where the
  IMF’s uses the largest effect of all of them, so the combined test
  here is milder. The numbers have not changed.

- Every paper and report cited in the help pages has a DOI or a link.

- README: removed the link to the technical working paper, which was
  withdrawn from charlescoverdale.github.io on 5 December 2026 and now
  returns HTTP 404.

## debtkit 0.1.4

CRAN release: 2026-11-01

Bug-fix release.
[`dk_sustainability_gap()`](https://charlescoverdale.github.io/debtkit/reference/dk_sustainability_gap.md)
overstated S2 whenever `ageing_costs` was non-zero. Also a citation
correction and two documentation changes.

### S2 added the present value of ageing costs to an annual balance

S2 is a permanent change in the primary balance, a share of GDP per
year.
[`dk_sustainability_gap()`](https://charlescoverdale.github.io/debtkit/reference/dk_sustainability_gap.md)
added the net present value of future ageing costs, a stock, to it:
`ageing_costs * (1 + g) / (r - g)`. For the help page example (r = 2.5%,
g = 1.5%, ageing costs of 2 pp) that put 2.03 of GDP into the indicator,
and S2 came out at 204.9 pp. The correct term is the annuity value of
that present value, which for the permanent step increase the function
assumes is `ageing_costs` itself, so the example’s S2 is 3.9 pp. The
same fix removes two artefacts of the old formula: with r \< g, ageing
costs reduced S2, and with r = g, S2 was `Inf` with a warning. S1 is
unchanged.

### dk_bohn_test() no longer calls a failed test “Not sustainable”

Bohn’s condition is sufficient for sustainability, not necessary. When
`rho` is not positive and significant the printed verdict now says the
condition is not met and that this is no evidence of a stabilising
response, rather than “Not sustainable”. The `sustainable` element is
unchanged. The README example also now passes lagged debt, as the `debt`
argument requires; it passed current debt.

### The Blanchard citation pointed at the wrong paper

The package cites Blanchard (1990) for the debt dynamics framework, but
the DOI given was `10.1787/budget-v2-art12-en`. That DOI resolves, which
is why it survived CRAN’s incoming check, but CrossRef records it as a
2003 item in the *OECD Journal on Budgeting* carrying no title and no
listed authors. It is not the 1990 paper.

The correct reference is `10.1787/435618162862`, “Suggestions for a New
Set of Fiscal Indicators”, OECD Economics Department Working Papers,
1990, whose CrossRef title and year match the claim exactly. Corrected
in DESCRIPTION and in the `@references` for
[`dk_decompose()`](https://charlescoverdale.github.io/debtkit/reference/dk_decompose.md),
[`dk_project()`](https://charlescoverdale.github.io/debtkit/reference/dk_project.md)
and
[`dk_rg()`](https://charlescoverdale.github.io/debtkit/reference/dk_rg.md).

### dk_fan_chart() documents what `seed` does to your random stream

Passing `seed` calls [`set.seed()`](https://rdrr.io/r/base/Random.html)
and does not restore the previous state, so the caller’s stream is left
reseeded. That behaviour is unchanged: the save-and-restore
implementation was removed at CRAN’s request in 0.1.2 because it
manipulated `.GlobalEnv`, and reinstating it would re-open a question a
reviewer has already settled. It is now stated in a “Random number
generation” section on the help page instead, with the workaround,
rather than being left for users to discover.

## debtkit 0.1.3

CRAN release: 2026-09-08

- [`dk_gfn()`](https://charlescoverdale.github.io/debtkit/reference/dk_gfn.md)
  now returns an S3 object of class `dk_gfn` with dedicated
  [`print()`](https://rdrr.io/r/base/print.html) and
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) methods,
  consistent with other debtkit functions.

## debtkit 0.1.2

CRAN release: 2026-03-31

- Removed `.GlobalEnv` modification in
  [`dk_fan_chart()`](https://charlescoverdale.github.io/debtkit/reference/dk_fan_chart.md)
  seed handling, per CRAN policy.

## debtkit 0.1.1

- Fixed Bohn (1998) DOI: replaced defunct JSTOR DOI with QJE publisher
  DOI (10.1162/003355398555793).

## debtkit 0.1.0

- Initial release.
- Deterministic debt projections via
  [`dk_project()`](https://charlescoverdale.github.io/debtkit/reference/dk_project.md)
  using the standard debt dynamics equation.
- Historical decomposition of debt changes into interest, growth,
  primary balance, and stock-flow adjustment effects via
  [`dk_decompose()`](https://charlescoverdale.github.io/debtkit/reference/dk_decompose.md).
- Interest rate-growth differential and debt-stabilising primary balance
  via
  [`dk_rg()`](https://charlescoverdale.github.io/debtkit/reference/dk_rg.md).
- Bohn (1998) fiscal reaction function estimation with OLS,
  rolling-window, and quadratic methods via
  [`dk_bohn_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_bohn_test.md).
  HAC (Newey-West) standard errors via `robust_se = TRUE`.
- Stochastic debt fan charts via Monte Carlo simulation using
  [`dk_fan_chart()`](https://charlescoverdale.github.io/debtkit/reference/dk_fan_chart.md)
  and
  [`dk_estimate_shocks()`](https://charlescoverdale.github.io/debtkit/reference/dk_estimate_shocks.md).
  Supports bootstrap residual resampling.
- Six standardised IMF stress tests via
  [`dk_stress_test()`](https://charlescoverdale.github.io/debtkit/reference/dk_stress_test.md),
  with optional data-driven calibration.
- IMF-style heat map risk assessment via
  [`dk_heat_map()`](https://charlescoverdale.github.io/debtkit/reference/dk_heat_map.md).
- Gross financing needs projection via
  [`dk_gfn()`](https://charlescoverdale.github.io/debtkit/reference/dk_gfn.md).
- European Commission S1/S2 sustainability gap indicators via
  [`dk_sustainability_gap()`](https://charlescoverdale.github.io/debtkit/reference/dk_sustainability_gap.md).
- Scenario comparison via
  [`dk_compare()`](https://charlescoverdale.github.io/debtkit/reference/dk_compare.md).
- Built-in sample data via
  [`dk_sample_data()`](https://charlescoverdale.github.io/debtkit/reference/dk_sample_data.md).
