# Download the data used in the paper. Run from the package folder with
#   Rscript paper/get_data.R
# The two files it writes are kept in the repository, so the figures can be
# redrawn without it.

library(readxl)
library(readimf)

# ---- US federal budget: Historical Tables, Budget for fiscal year 2027 -------
# Everything is for fiscal years. The interest series on FRED (FYOINT) is not
# used: it is net interest up to 2014 and something larger from 2015.
base <- "https://www.whitehouse.gov/wp-content/uploads/2026/04/hist%s_fy2027.xlsx"

omb <- function(table) {
  file <- tempfile(fileext = ".xlsx")
  download.file(sprintf(base, table), file, mode = "wb", quiet = TRUE)
  x <- read_excel(file, sheet = 1, col_names = FALSE, col_types = "text",
                  range = cell_limits(c(1, 1), c(NA, NA)), .name_repair = "minimal")
  unname(as.matrix(x))
}
column <- function(x, title, heading, col, name) {
  stopifnot(startsWith(x[1, 1], title), heading %in% x[, col])
  keep <- grepl("^[0-9]{4}$", x[, 1])
  out <- data.frame(year = as.integer(x[keep, 1]), value = as.numeric(x[keep, col]))
  setNames(out, c("year", name))
}

balance <- column(omb("01z1"), "Table 1.1 ", "Surplus or Deficit (-)", 4, "balance")
debt <- column(omb("07z1"), "Table 7.1 ", "Equals: Held by the Public", 4, "debt")
gdp <- column(omb("10z1"), "Table 10.1 ", "GDP (in\nbillions of\ndollars)", 2, "gdp")
gdp$gdp <- gdp$gdp * 1000   # billions to millions of dollars

by_function <- omb("03z1")
stopifnot(startsWith(by_function[1, 1], "Table 3.1 "),
          by_function[3, 1] == "In millions of dollars:")
row <- which(by_function[, 1] == "Net interest")[1]
keep <- grepl("^[0-9]{4}$", by_function[2, ])
interest <- data.frame(year = as.integer(by_function[2, keep]),
                       net_interest = as.numeric(by_function[row, keep]))

us <- Reduce(function(a, b) merge(a, b, by = "year"),
             list(debt, balance, interest, gdp))
stopifnot(!anyNA(us), all(diff(us$year) == 1))
write.csv(us, "paper/data/us_budget.csv", row.names = FALSE)

# ---- General government gross debt: IMF World Economic Outlook ---------------
weo <- as.data.frame(imf_weo("GGXWDG_NGDP", country = c("JPN", "USA", "GBR"),
                             start = 1990, end = 2025))
write.csv(weo[, c("country", "period", "value")], "paper/data/imf_debt.csv",
          row.names = FALSE)
print(attributes(weo)[c("imf_dataflow", "imf_retrieved")])
