# 03_tables.R
# Generate booktabs LaTeX table fragments from derived estimation outputs.
#
# Outputs:
#   tabs/coverage.tex                 (included in ms/street_sense.tex)
#   tabs/validation.tex               (included in ms/street_sense.tex)
#   tabs/road_conditions.tex          (included in ms/street_sense.tex)
#   tabs/wayne_income.tex             (included in ms/street_sense.tex)
#   tabs/muse_questionnaire.tex       (included in ms/street_sense.tex)
#   tabs/muse_focused.tex             (included in ms/street_sense.tex)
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
val_df <- readRDS(file.path(DATA_DERIVED_DIR, "validation_summary.rds"))
summary_df <- readRDS(file.path(DATA_DERIVED_DIR, "road_conditions_summary.rds"))
wayne_df <- readRDS(file.path(DATA_DERIVED_DIR, "wayne_income_summary.rds"))
muse_q_summary <- readRDS(file.path(DATA_DERIVED_DIR, "muse_questionnaire_summary.rds"))
muse_f_summary <- readRDS(file.path(DATA_DERIVED_DIR, "muse_focused_summary.rds"))

# 2. Export manuscript tables ---
write_atomic(file.path(TABS_DIR, "coverage.tex"), tab_coverage(coverage_df))
write_atomic(file.path(TABS_DIR, "validation.tex"), tab_validation(val_df))
write_atomic(file.path(TABS_DIR, "road_conditions.tex"), tab_road_conditions(summary_df))
write_atomic(file.path(TABS_DIR, "wayne_income.tex"), tab_wayne_income(wayne_df))
write_atomic(file.path(TABS_DIR, "muse_questionnaire.tex"), tab_muse_questionnaire(muse_q_summary))
write_atomic(file.path(TABS_DIR, "muse_focused.tex"), tab_muse_focused(muse_f_summary))
message("Wrote manuscript tables under ", TABS_DIR)

# 3. Export Beamer slide table ---
slides_path <- file.path(TABS_DIR, "road_conditions_slides.tex")
write_atomic(slides_path, tab_road_conditions_slides(summary_df))
message("Wrote ", slides_path)
