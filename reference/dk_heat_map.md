# IMF-Style Risk Heat Map

Classifies sovereign debt risk as low, medium, or high from debt-to-GDP,
gross financing needs, and optional debt-profile indicators, using
thresholds in the IMF's 2013 guidance note. Advanced economies and
emerging markets use different thresholds. A value is low below the
first threshold, high above the second and medium in between.

## Usage

``` r
dk_heat_map(
  debt,
  gross_financing_needs,
  debt_profile = NULL,
  country_type = c("ae", "em")
)
```

## Arguments

- debt:

  Numeric scalar. Debt-to-GDP ratio.

- gross_financing_needs:

  Numeric scalar. Gross financing needs as a share of GDP.

- debt_profile:

  Optional named list of debt-profile indicators (all as ratios):

  share_st_debt

  :   Share of short-term debt in total debt.

  fx_share

  :   Share of foreign-currency-denominated debt.

  nonresident_share

  :   Share of debt held by non-residents.

  bank_share

  :   Share of debt held by domestic banks.

  change_st_debt

  :   Year-on-year change in the share of short-term debt in total debt
      (`0.01` for a rise of 1 percentage point).

- country_type:

  Character. Either `"ae"` (advanced economy, default) or `"em"`
  (emerging market).

## Value

An S3 object of class `dk_heatmap` containing:

- ratings:

  Named list of risk ratings (`"low"`, `"medium"`, or `"high"`) for each
  indicator, `NA` where there is no benchmark.

- overall:

  Character. Overall risk level: `"high"` if any indicator is high,
  `"medium"` if any is medium, otherwise `"low"`.

- values:

  Named list of input values.

- thresholds:

  The thresholds used for classification.

- country_type:

  The country type used.

## Details

For debt and gross financing needs, in per cent of GDP, the first
threshold is the level above which the note asks for a deeper analysis
(paragraph 7) and the second is its debt burden benchmark (Table 7):

|                       |                    |                  |
|-----------------------|--------------------|------------------|
| Indicator             | Advanced economies | Emerging markets |
| Debt                  | 60 and 85          | 50 and 70        |
| Gross financing needs | 15 and 20          | 10 and 15        |

The debt-profile benchmarks are the lower and upper early warning
benchmarks in Tables 5a and 5b of the guidance note, in per cent of
total debt:

|                     |                    |                  |
|---------------------|--------------------|------------------|
| Indicator           | Advanced economies | Emerging markets |
| `nonresident_share` | 30 and 45          | 15 and 45        |
| `fx_share`          | none               | 20 and 60        |
| `change_st_debt`    | 1 and 1.5          | 0.5 and 1        |

The IMF sets no foreign-currency benchmark for advanced economies, so
`fx_share` is reported but not rated for them. It also has none for
`share_st_debt` or `bank_share`: those thresholds (10 and 15 per cent,
and 15 and 25 per cent) are this package's own.

The IMF's heat map is built differently. It rates debt and financing
needs by whether they pass the benchmark in the baseline (high) or only
in a stress test (medium), and it gives no overall rating. The overall
rating here is this package's own.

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
hm <- dk_heat_map(
  debt = 0.90,
  gross_financing_needs = 0.18,
  debt_profile = list(nonresident_share = 0.35, share_st_debt = 0.12),
  country_type = "ae"
)
hm
#> 
#> ── IMF-Style Risk Heat Map (Advanced Economy) ──────────────────────────────────
#> 
#>   Debt / GDP                          90%    HIGH
#>   Gross financing needs / GDP         18%    MEDIUM
#>   Short-term debt share               12%    MEDIUM
#>   Non-resident share                  35%    MEDIUM
#> 
#> ────────────────────────────────────────────────────────────────────────────────
#>   Overall risk:                             HIGH
```
