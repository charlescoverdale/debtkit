# make_slide_figures.R (debtkit)
# Prepare slide-ready figures:
#  1. Copy the paper's stochastic fan chart as the hero figure
#  2. Copy the four gallery figures (decompose, cross-country, stress, bohn)
#  3. Copy the deep-dive figure (Bohn regression scatter)
#  4. Generate a QR code pointing to the paper PDF
#
# Usage:  Rscript make_slide_figures.R

suppressPackageStartupMessages({
  if (!requireNamespace("qrcode", quietly = TRUE)) {
    install.packages("qrcode", repos = "https://cloud.r-project.org")
  }
  library(qrcode)
})

fig_dir <- "figures"
if (!dir.exists(fig_dir)) dir.create(fig_dir, recursive = TRUE)

# ------------------------------------------------------------------
# 1. Hero figure: US ten-year stochastic fan chart
# ------------------------------------------------------------------
src_hero <- file.path("..", "figures", "fig3_fan.pdf")
dst_hero <- file.path(fig_dir, "hero_figure.pdf")

if (file.exists(src_hero)) {
  file.copy(src_hero, dst_hero, overwrite = TRUE)
  cat("Copied hero figure to", dst_hero, "\n")
} else {
  stop("Source figure not found: ", src_hero,
       ". Run the paper's make_figures.R first.")
}

# ------------------------------------------------------------------
# 2. Gallery and deep-dive: copy five paper figures verbatim
# ------------------------------------------------------------------
gallery_files <- c(
  "fig1_decompose.pdf",     # gallery: historical decomposition
  "fig2_cross_country.pdf", # gallery: cross-country trajectories
  "fig4_stress.pdf",        # gallery: IMF stress tests
  "fig5_bohn.pdf"           # gallery + deep-dive: Bohn fiscal reaction
)

for (f in gallery_files) {
  src <- file.path("..", "figures", f)
  dst <- file.path(fig_dir, f)
  if (file.exists(src)) {
    file.copy(src, dst, overwrite = TRUE)
    cat("Copied", f, "\n")
  } else {
    stop("Source figure not found: ", src)
  }
}

# ------------------------------------------------------------------
# 3. QR code to the paper PDF on the publications page
# ------------------------------------------------------------------
paper_url <- paste0(
  "https://github.com/charlescoverdale/debtkit/blob/main/",
  "paper/rj_submit/RJwrapper.pdf"
)

qr <- qr_code(paper_url, ecl = "M")
png(
  filename = file.path(fig_dir, "qrcode_paper.png"),
  width = 800, height = 800, res = 300, bg = "white"
)
par(mar = rep(0, 4))
plot(qr)
dev.off()

cat("QR code written to", file.path(fig_dir, "qrcode_paper.png"), "\n")
