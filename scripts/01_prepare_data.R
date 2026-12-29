# 01_prepare_data.R
# Load raw Google Street View metadata, 2018 MTurk coding exports, and saved
# Muse Spark 1.3 responses, and write analysis-ready derived RDS panels.
#
# Outputs:
#   data/derived/coverage_summary.rds
#   data/derived/road_conditions_panel.rds
#   data/derived/wayne_income_panel.rds
#   data/derived/muse_questionnaire_panel.rds
#   data/derived/muse_focused_panel.rds

source(file.path("R", "config.R"))
source(file.path("R", "io.R"))

# 1. Summarize Street View coverage across all five study areas ---
dir.create(DATA_DERIVED_DIR, recursive = TRUE, showWarnings = FALSE)
coverage <- load_coverage_summary()
message("Street View coverage by study area:")
print(as.data.frame(dplyr::mutate(coverage, coverage_pct = round(.data$coverage_pct, 1))))
saveRDS(coverage, file.path(DATA_DERIVED_DIR, "coverage_summary.rds"))

# 2. Load and recode 2018 four-city panel ---
panel <- load_all_cities()
counts <- table(panel$city)
message(
  sprintf(
    "Prepared four-city panel: %d rows (%s)",
    nrow(panel),
    paste(names(counts), counts, sep = "=", collapse = ", ")
  )
)
saveRDS(panel, file.path(DATA_DERIVED_DIR, "road_conditions_panel.rds"))

# 3. Load and recode Wayne County income panel ---
wayne_panel <- load_wayne_income()
non_missing_income <- sum(!is.na(wayne_panel$UsTract2010_AcsIncomePerCapita))
message(
  sprintf(
    "Prepared Wayne income panel: %d rows (%d with tract income)",
    nrow(wayne_panel),
    non_missing_income
  )
)
saveRDS(wayne_panel, file.path(DATA_DERIVED_DIR, "wayne_income_panel.rds"))

# 4. Load saved Muse Spark 1.3 responses ---
muse_q <- load_muse_questionnaire()
message(
  sprintf(
    "Prepared Muse five-site questionnaire panel: %d rows (%d usable views)",
    nrow(muse_q),
    sum(muse_q$image_available)
  )
)
saveRDS(muse_q, file.path(DATA_DERIVED_DIR, "muse_questionnaire_panel.rds"))

muse_f <- load_muse_focused()
message(sprintf("Prepared Muse focused Jakarta/Lagos panel: %d starts", nrow(muse_f)))
saveRDS(muse_f, file.path(DATA_DERIVED_DIR, "muse_focused_panel.rds"))
