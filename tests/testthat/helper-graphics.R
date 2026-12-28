# Draw to a null device and keep what a graphics function was called with
capture_calls <- function(expr, fun) {
  calls <- list()
  local_mocked_bindings(
    !!fun := function(...) {
      calls[[length(calls) + 1]] <<- list(...)
      getExportedValue("graphics", fun)(...)
    },
    .package = "debtkit"
  )
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  force(expr)
  calls
}
