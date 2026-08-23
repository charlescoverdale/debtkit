# CRAN submission comments: debtkit 0.1.3

## Reason for this submission

This is a small update to debtkit 0.1.2, currently on CRAN.

`dk_gfn()` now returns an S3 object of class `dk_gfn`, with dedicated
`print()` and `plot()` methods. It previously returned a bare data frame,
which made it the one gross financing needs function in the package
without the presentation methods its siblings have. This brings it into
line with the rest of the interface.

## Compatibility

The returned object still inherits from `data.frame`, so existing code
that subsets, filters, or passes the result to other functions is
unaffected. Code that relied on `print()` producing the default data
frame output will now see the formatted `dk_gfn` output instead.

## R CMD check results

0 errors | 0 warnings | 0 notes

Local check: macOS (aarch64), R 4.5.2, `devtools::check(cran = TRUE)`.

## Downstream dependencies

None.
