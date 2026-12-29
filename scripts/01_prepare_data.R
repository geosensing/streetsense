# 01_prepare_data.R
# Load raw Google Street View metadata and 2018 MTurk coding exports, recode
# road-condition indicators, and write analysis-ready derived RDS panels.
#
# Outputs:
#   data/derived/road_conditions_panel.rds
#   data/derived/wayne_income_panel.rds

source(file.path("R", "config.R"))
source(file.path("R", "io.R"))

# 1. Load and recode four-city panel ---
dir.create(DATA_DERIVED_DIR, recursive = TRUE, showWarnings = FALSE)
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

# 2. Load and recode Wayne County income panel ---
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
