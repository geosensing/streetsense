# 03_tables.R
# Generate booktabs LaTeX table fragments from derived estimation outputs.
#
# Outputs:
#   tabs/coverage.tex                 (included in ms/street_sense.tex)
#   tabs/road_conditions.tex          (included in ms/street_sense.tex)
#   tabs/road_conditions_slides.tex   (included in present/streetsense.tex)

source(file.path("R", "config.R"))
source(file.path("R", "tables.R"))

write_atomic <- function(path, content) {
  tmp <- paste0(path, ".tmp")
  writeLines(content, tmp, useBytes = TRUE)
  invisible(file.rename(tmp, path))
}

# 1. Read derived summaries ---
dir.create(TABS_DIR, recursive = TRUE, showWarnings = FALSE)
coverage_df <- readRDS(file.path(DATA_DERIVED_DIR, "coverage_summary.rds"))
summary_df <- readRDS(file.path(DATA_DERIVED_DIR, "road_conditions_summary.rds"))

# 2. Export coverage table ---
cov_path <- file.path(TABS_DIR, "coverage.tex")
write_atomic(cov_path, tab_coverage(coverage_df))
message("Wrote ", cov_path)

# 3. Export manuscript road-conditions table ---
ms_path <- file.path(TABS_DIR, "road_conditions.tex")
write_atomic(ms_path, tab_road_conditions(summary_df))
message("Wrote ", ms_path)

# 4. Export Beamer slide table ---
slides_path <- file.path(TABS_DIR, "road_conditions_slides.tex")
write_atomic(slides_path, tab_road_conditions_slides(summary_df))
message("Wrote ", slides_path)
