# CRAN submission comments: debtkit 0.1.4

## Reason for this submission

A patch to 0.1.3. One computed value changes: `dk_sustainability_gap()`
added the present value of future ageing costs (a stock) to the S2
indicator (an annual flow), so S2 was overstated whenever `ageing_costs`
was non-zero (204.9 pp of GDP for the help page example, now 3.9 pp). It
now adds the annuity value, as the European Commission's definition
requires. The printed verdict of `dk_bohn_test()` is reworded so that a
failed sufficient condition is not reported as "Not sustainable". Also one
citation correction and one documentation addition, below.

## Corrected DOI

The package cites Blanchard (1990) for the debt dynamics framework. The
DOI given was `10.1787/budget-v2-art12-en`, which resolves, so it passed
the incoming check, but CrossRef records it as a 2003 item in the OECD
Journal on Budgeting with no title and no listed authors. It is not the
paper being cited.

Replaced with `10.1787/435618162862`, "Suggestions for a New Set of
Fiscal Indicators", OECD Economics Department Working Papers, 1990. I
verified against CrossRef that its title and year match the claim.
Corrected in DESCRIPTION and in the references for `dk_decompose()`,
`dk_project()` and `dk_rg()`.

## Documentation of the `seed` argument

`dk_fan_chart(seed = )` calls `set.seed()` without restoring the previous
state, so the caller's random stream is left reseeded. The behaviour is
unchanged in this release. The save-and-restore implementation was removed
at your request in 0.1.2 because it manipulated `.GlobalEnv`, so rather
than reinstate it I have documented the behaviour and the workaround in a
"Random number generation" section on the help page. If you would prefer
the restore back in a form that does not touch `.GlobalEnv` directly, I am
happy to add it.

## R CMD check results

0 errors | 0 warnings | 0 notes

Local check: macOS (aarch64), R 4.5.2, `devtools::check(cran = TRUE)`.
The local run emits "checking for future file timestamps: unable to verify
current time", which is the checking machine being unable to reach
worldclockapi.com rather than a package fault.

## Downstream dependencies

None.
