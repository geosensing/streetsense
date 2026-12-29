# 02_estimate.R
# Compute city-level road-condition means, road-type OLS regressions, and
# Wayne County tract-income quintile OLS regressions from derived panels.
#
# Outputs:
#   data/derived/road_conditions_summary.rds
#   data/derived/road_type_models.rds
#   data/derived/wayne_income_models.rds

source(file.path("R", "config.R"))
source(file.path("R", "analysis.R"))

# 1. Load derived panels ---
panel <- readRDS(file.path(DATA_DERIVED_DIR, "road_conditions_panel.rds"))
wayne_panel <- readRDS(file.path(DATA_DERIVED_DIR, "wayne_income_panel.rds"))

# 2. City-level road condition means ---
summary_df <- summarize_road_conditions(panel)
saveRDS(summary_df, file.path(DATA_DERIVED_DIR, "road_conditions_summary.rds"))
message("Road conditions by city:")
print(as.data.frame(dplyr::mutate(summary_df, dplyr::across(where(is.double), \(x) round(x, 2)))))

# 3. Cross-city road-type regressions ---
road_models <- estimate_road_type_models(panel)
saveRDS(road_models, file.path(DATA_DERIVED_DIR, "road_type_models.rds"))
message("Road-type OLS coefficients:")
print(as.data.frame(dplyr::mutate(road_models, dplyr::across(where(is.double), \(x) round(x, 4)))))

# 4. Wayne County income quintile regressions ---
wayne_models <- estimate_wayne_income_models(wayne_panel)
saveRDS(wayne_models, file.path(DATA_DERIVED_DIR, "wayne_income_models.rds"))
message("Wayne income quintile OLS coefficients:")
print(as.data.frame(dplyr::mutate(wayne_models, dplyr::across(where(is.double), \(x) round(x, 4)))))
