# Figures and numbers for the debtkit paper and slides. Run from the package
# folder, after installing the package:
#   Rscript paper/make_figures.R
# The data come from paper/get_data.R. Every number quoted in the paper is
# saved to paper/rj_submit/numbers.rds and read from there.

suppressPackageStartupMessages({
  library(debtkit)
  library(ggplot2)
  library(showtext)
})

font_add("HelveticaNeue",
         regular = "/System/Library/Fonts/Helvetica.ttc",
         bold = "/System/Library/Fonts/Helvetica.ttc",
         italic = "/System/Library/Fonts/Helvetica.ttc")
showtext_auto()
showtext_opts(dpi = 300)

save_figure <- function(name, plot, height = 3.2) {
  file <- file.path("paper/figures", name)
  ggsave(file, plot, width = 5.5, height = height, device = cairo_pdf)
  file.copy(file, file.path("paper/rj_submit/figures", name), overwrite = TRUE)
}

ok_blue   <- "#0072B2"
ok_orange <- "#E69F00"
ok_green  <- "#009E73"
ok_red    <- "#D55E00"
ok_purple <- "#CC79A7"
ok_sky    <- "#56B4E9"
ok_grey   <- "#999999"
fam <- "HelveticaNeue"

theme_wp <- function(base_size = 10) {
  theme_bw(base_size = base_size, base_family = fam) +
    theme(
      plot.title = element_blank(), plot.subtitle = element_blank(),
      plot.caption = element_blank(), panel.border = element_blank(),
      panel.grid.minor = element_blank(),
      panel.grid.major.x = element_blank(),
      panel.grid.major.y = element_line(linewidth = 0.25, colour = "grey85"),
      axis.line = element_line(linewidth = 0.35, colour = "grey25"),
      axis.ticks = element_line(linewidth = 0.35, colour = "grey25"),
      axis.ticks.length = unit(2.5, "pt"),
      axis.text = element_text(size = base_size, colour = "grey20"),
      axis.title = element_text(size = base_size, colour = "grey20"),
      legend.position = "bottom", legend.title = element_blank(),
      legend.text = element_text(size = base_size - 1, family = fam),
      legend.key.height = unit(10, "pt"),
      legend.key.width = unit(22, "pt"),
      legend.spacing.x = unit(10, "pt"),
      legend.margin = margin(4, 0, 0, 0),
      plot.margin = margin(6, 10, 6, 6)
    )
}

percent <- function(x) paste0(x, "%")

# ---- US federal budget, fiscal years -----------------------------------------
budget <- read.csv("paper/data/us_budget.csv")
n <- nrow(budget)
panel <- data.frame(
  year = budget$year[-1],
  debt = (budget$debt / budget$gdp)[-1],
  # Net interest paid in the year over debt at the start of it
  interest_rate = budget$net_interest[-1] / budget$debt[-n],
  gdp_growth = budget$gdp[-1] / budget$gdp[-n] - 1,
  # The deficit without net interest
  primary_balance = ((budget$balance + budget$net_interest) / budget$gdp)[-1]
)
us <- panel[panel$year >= 2003, ]
last <- tail(us, 1)

# ---- Figure 1: what changed the debt ratio -----------------------------------
decomp <- dk_decompose(us$debt, us$interest_rate, us$gdp_growth,
                       us$primary_balance, years = us$year)
d1 <- decomp$data
parts <- c(Interest = "interest_effect", Growth = "growth_effect",
           `Primary deficit` = "primary_balance_effect",
           `Stock-flow adj.` = "sfa")
stopifnot(all.equal(rowSums(d1[parts]), d1$change, check.attributes = FALSE))
long <- do.call(rbind, lapply(names(parts), function(nm) {
  data.frame(year = d1$year, value = 100 * d1[[parts[[nm]]]], component = nm)
}))
long$component <- factor(long$component, levels = names(parts))

p1 <- ggplot(long, aes(year, value, fill = component)) +
  geom_col(width = 0.75) +
  geom_hline(yintercept = 0, linewidth = 0.3, colour = "grey60") +
  geom_point(data = data.frame(year = d1$year, value = 100 * d1$change),
             aes(year, value), inherit.aes = FALSE, colour = "grey15",
             size = 1.6) +
  scale_fill_manual(values = c(Interest = ok_red, Growth = ok_green,
                               `Primary deficit` = ok_orange,
                               `Stock-flow adj.` = ok_grey)) +
  scale_x_continuous(breaks = seq(2004, 2024, 4)) +
  labs(x = NULL, y = "Change in debt (points of GDP)") +
  guides(fill = guide_legend(nrow = 1)) +
  theme_wp()
save_figure("fig1_decompose.pdf", p1)

# ---- Figure 2: three countries, same definition ------------------------------
imf <- read.csv("paper/data/imf_debt.csv")
imf$country <- factor(c(JPN = "Japan", USA = "United States",
                        GBR = "United Kingdom")[imf$country],
                      levels = c("Japan", "United States", "United Kingdom"))
p2 <- ggplot(imf, aes(period, value, colour = country, linetype = country)) +
  geom_line(linewidth = 0.8) +
  scale_colour_manual(values = c(Japan = ok_orange, `United States` = ok_blue,
                                 `United Kingdom` = ok_purple)) +
  scale_linetype_manual(values = c(Japan = "longdash",
                                   `United States` = "solid",
                                   `United Kingdom` = "dotdash")) +
  scale_x_continuous(breaks = seq(1990, 2025, 5)) +
  scale_y_continuous(labels = percent, limits = c(0, NA)) +
  labs(x = NULL, y = "Gross debt (% of GDP)") +
  theme_wp()
save_figure("fig2_cross_country.pdf", p2, height = 3.4)

# ---- Figure 3: fan chart -----------------------------------------------------
shocks <- dk_estimate_shocks(us$gdp_growth, us$interest_rate,
                             us$primary_balance, method = "var",
                             years = us$year)
fan <- dk_fan_chart(debt = last$debt, interest_rate = last$interest_rate,
                    gdp_growth = last$gdp_growth,
                    primary_balance = last$primary_balance,
                    shocks = shocks, n_sim = 2000, horizon = 10, seed = 42)
q <- 100 * fan$quantiles
df3 <- data.frame(year = last$year + 0:10, t(q), baseline = 100 * fan$baseline)

p3 <- ggplot(df3, aes(year)) +
  geom_ribbon(aes(ymin = q10, ymax = q90, fill = "80% band")) +
  geom_ribbon(aes(ymin = q25, ymax = q75, fill = "50% band")) +
  geom_line(aes(y = q50, colour = "Median", linetype = "Median"),
            linewidth = 0.8) +
  geom_line(aes(y = baseline, colour = "Baseline", linetype = "Baseline"),
            linewidth = 0.6) +
  scale_fill_manual(name = NULL, values = c(`80% band` = "#CCE3F0",
                                            `50% band` = "#8CBFDD")) +
  scale_colour_manual(name = NULL,
                      values = c(Median = ok_blue, Baseline = ok_red)) +
  scale_linetype_manual(name = NULL,
                        values = c(Median = "solid", Baseline = "longdash")) +
  scale_x_continuous(breaks = seq(2025, 2035, 2)) +
  scale_y_continuous(labels = percent) +
  labs(x = NULL, y = "US federal debt (% of GDP)") +
  theme_wp()
save_figure("fig3_fan.pdf", p3)

# ---- Figure 4: stress tests --------------------------------------------------
stress <- dk_stress_test(debt = last$debt, interest_rate = last$interest_rate,
                         gdp_growth = last$gdp_growth,
                         primary_balance = last$primary_balance, horizon = 5)
scenario_names <- c(
  interest_rate = "Interest rate +2 points",
  contingent = "Contingent liabilities, 10% of GDP",
  combined = "Combined",
  primary_balance = "Primary balance -1 point",
  growth = "Growth -1 point",
  baseline = "Baseline (exchange rate: the same)")
stopifnot(all.equal(stress$scenarios$exchange_rate, stress$scenarios$baseline))
df4 <- do.call(rbind, lapply(names(scenario_names), function(nm) {
  data.frame(year = last$year + stress$scenarios$year,
             debt = 100 * stress$scenarios[[nm]], scenario = scenario_names[[nm]])
}))
df4$scenario <- factor(df4$scenario, levels = scenario_names)

p4 <- ggplot(df4, aes(year, debt, colour = scenario, linetype = scenario)) +
  geom_line(linewidth = 0.75) +
  scale_colour_manual(values = c(ok_red, ok_green, ok_purple, ok_orange,
                                 ok_blue, "grey30")) +
  scale_linetype_manual(values = c("solid", "longdash", "dotdash", "dotted",
                                   "dashed", "solid")) +
  scale_y_continuous(labels = percent) +
  labs(x = NULL, y = "US federal debt (% of GDP)") +
  guides(colour = guide_legend(nrow = 3), linetype = guide_legend(nrow = 3)) +
  theme_wp()
save_figure("fig4_stress.pdf", p4, height = 3.5)

# ---- Figure 5: Bohn's test, two periods --------------------------------------
periods <- list(early = panel[panel$year >= 1947 & panel$year <= 1995, ],
                late = us)
bohn <- lapply(periods, function(x) {
  # debt at the end of the year before, as in the figure
  dk_bohn_test(x$primary_balance[-1], x$debt[-nrow(x)], robust_se = TRUE)
})
df5 <- do.call(rbind, lapply(names(periods), function(nm) {
  x <- periods[[nm]]
  data.frame(lagged = 100 * x$debt[-nrow(x)], pb = 100 * x$primary_balance[-1],
             period = sprintf("%d to %d", x$year[2], max(x$year)), id = nm)
}))
lines5 <- do.call(rbind, lapply(names(bohn), function(nm) {
  x <- df5[df5$id == nm, ]
  b <- stats::coef(bohn[[nm]]$model)
  at <- range(x$lagged)
  data.frame(lagged = at, pb = 100 * b[[1]] + b[[2]] * at, period = x$period[1])
}))

p5 <- ggplot(df5, aes(lagged, pb, colour = period, shape = period)) +
  geom_hline(yintercept = 0, linewidth = 0.3, colour = "grey60",
             linetype = "dashed") +
  geom_point(size = 1.8) +
  geom_line(data = lines5, linewidth = 0.7, show.legend = FALSE) +
  scale_colour_manual(values = c(ok_blue, ok_red)) +
  scale_x_continuous(labels = percent) +
  scale_y_continuous(labels = percent) +
  labs(x = "Debt at the end of the year before (% of GDP)",
       y = "Primary balance (% of GDP)") +
  theme_wp()
save_figure("fig5_bohn.pdf", p5)

# MacKinnon (2010), Table 2: 5 per cent, a constant and no trend. The sign is changed
# because a stabilising response is positive.
n1 <- bohn$early$n_obs
dickey_fuller <- 2.86154 + 2.8903 / n1 + 4.234 / n1^2 + 40.040 / n1^3

# The same regression for other first years, with both kinds of standard error
starts <- do.call(rbind, lapply(1948:1965, function(first) {
  x <- panel[panel$year >= first - 1 & panel$year <= 1995, ]
  fit <- lapply(c(FALSE, TRUE), function(robust) {
    dk_bohn_test(x$primary_balance[-1], x$debt[-nrow(x)], robust_se = robust)
  })
  years <- nrow(x) - 1
  data.frame(first = first, rho = fit[[1]]$rho,
             ordinary = fit[[1]]$rho / fit[[1]]$rho_se, robust = fit[[2]]$rho / fit[[2]]$rho_se,
             critical = 2.86154 + 2.8903 / years + 4.234 / years^2 + 40.040 / years^3)
}))

# ---- Numbers quoted in the paper ---------------------------------------------
at <- function(year, col) 100 * d1[[col]][d1$year == year]
terminal <- 100 * stress$terminal
numbers <- list(
  version = as.character(packageVersion("debtkit")),  # the version the paper describes
  us = us, last = last, decomp = d1, totals = 100 * colSums(d1[c("change", parts)]),
  fan = q, baseline = 100 * fan$baseline, prob_above = fan$prob_above,
  var_root = max(Mod(eigen(shocks$var_coefficients)$values)),
  terminal = terminal,
  bohn = lapply(bohn, `[`, c("rho", "rho_se", "rho_pvalue", "n_obs")),
  dickey_fuller = dickey_fuller, starts = starts,
  size = read.csv("paper/data/bohn_size.csv"),  # from paper/bohn_size.R
  imf = do.call(rbind, lapply(split(imf, imf$country), function(x) {
    x <- x[!is.na(x$value), ]
    data.frame(Country = as.character(x$country[1]),
               first_year = x$period[1], first = x$value[1],
               last_year = max(x$period), last = x$value[which.max(x$period)],
               peak_year = x$period[which.max(x$value)], peak = max(x$value))
  }))
)

# The sentences in the paper that describe these numbers in words
stopifnot(
  # "the largest rise of the period was in 2020, and most of it was the deficit"
  d1$year[which.max(d1$change)] == 2020,
  at(2020, "primary_balance_effect") > 0.6 * at(2020, "change"),
  # "growth took more off the ratio than interest added in all but ... years"
  # (the years themselves are printed by the paper)
  sum(d1$growth_effect) + sum(d1$interest_effect) < 0,
  # "The interest rate and contingent liability tests end highest"
  names(sort(-terminal))[1:2] == c("interest_rate", "contingent"),
  # "the median stays close to the baseline"
  max(abs(q["q50", ] - 100 * fan$baseline)) < 1,
  # "the lower edge of the 80 per cent band ends below today's ratio"
  q["q10", 11] < 100 * last$debt, q["q90", 11] > 120,
  # the lines in Figure 5 are fitted to the points in it
  all.equal(stats::coef(stats::lm(pb ~ lagged, df5[df5$id == "late", ]))[[2]],
            bohn$late$rho),
  # "positive in the first period, negative in the second"
  bohn$early$rho > 0, bohn$early$rho_pvalue < 0.01,
  bohn$late$rho < 0, bohn$late$rho_pvalue > 0.05,
  # "well above" the Dickey-Fuller value
  bohn$early$rho / bohn$early$rho_se > 1.5 * dickey_fuller,
  # "For periods that start in any year from 1949 to 1956 ... above", "From 1957 ... below",
  # with either kind of error, "though the slope is still positive"
  with(starts[starts$first <= 1956, ], pmin(ordinary, robust) > critical),
  with(starts[starts$first >= 1957, ], pmax(ordinary, robust) < critical),
  starts$rho > 0,
  # "The growth and primary balance paths lie almost on top of each other"
  abs(terminal[["growth"]] - terminal[["primary_balance"]]) < 0.2
)
saveRDS(numbers, "paper/rj_submit/numbers.rds", version = 2)
print(round(terminal, 1)); print(round(q, 1)); print(numbers$imf); str(numbers$bohn)
