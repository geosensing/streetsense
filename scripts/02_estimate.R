# 02_estimate.R
# Compute city-level road-condition means, road-type OLS regressions, Wayne
# County tract-income quintile summaries and clustered contrasts, Muse Spark
# 1.3 summaries, and validation against the 300-image hand-coding audit.
#
# Outputs:
#   data/derived/road_conditions_summary.rds
#   data/derived/road_type_models.rds
#   data/derived/wayne_income_models.rds
#   data/derived/wayne_income_summary.rds
#   data/derived/wayne_clustered_contrast.rds
#   data/derived/muse_questionnaire_summary.rds
#   data/derived/muse_focused_summary.rds
#   data/derived/muse_hand_coding_summary.rds
#   data/derived/validation_summary.rds
#   data/derived/consensus_summary.rds

source(file.path("R", "config.R"))
source(file.path("R", "analysis.R"))

# 1. Load derived panels ---
panel <- readRDS(file.path(DATA_DERIVED_DIR, "road_conditions_panel.rds"))
followup <- readRDS(file.path(DATA_DERIVED_DIR, "followup_2019_panel.rds"))
hand_df <- readRDS(file.path(DATA_DERIVED_DIR, "hand_coding_panel.rds"))
wayne_panel <- readRDS(file.path(DATA_DERIVED_DIR, "wayne_income_panel.rds"))
muse_q <- readRDS(file.path(DATA_DERIVED_DIR, "muse_questionnaire_panel.rds"))
muse_f <- readRDS(file.path(DATA_DERIVED_DIR, "muse_focused_panel.rds"))

# 2. City-level road condition means ---
summary_df <- summarize_road_conditions(panel)
saveRDS(summary_df, file.path(DATA_DERIVED_DIR, "road_conditions_summary.rds"))
message("Road conditions by city (2018):")
print(as.data.frame(dplyr::mutate(summary_df, dplyr::across(where(is.double), \(x) round(x, 2)))))

# 3. Cross-city road-type regressions ---
road_models <- estimate_road_type_models(panel)
saveRDS(road_models, file.path(DATA_DERIVED_DIR, "road_type_models.rds"))

# 4. Wayne County income quintile summaries and two-way clustered contrast ---
wayne_models <- estimate_wayne_income_models(wayne_panel)
saveRDS(wayne_models, file.path(DATA_DERIVED_DIR, "wayne_income_models.rds"))

wayne_summary <- summarize_wayne_income(wayne_panel)
saveRDS(wayne_summary, file.path(DATA_DERIVED_DIR, "wayne_income_summary.rds"))

wayne_ci <- wayne_clustered_contrast(wayne_panel)
saveRDS(wayne_ci, file.path(DATA_DERIVED_DIR, "wayne_clustered_contrast.rds"))

# 5. Muse Spark 1.3 five-site questionnaire and focused comparisons ---
muse_q_summary <- summarize_muse_questionnaire(muse_q)
saveRDS(muse_q_summary, file.path(DATA_DERIVED_DIR, "muse_questionnaire_summary.rds"))

muse_f_summary <- summarize_muse_focused(muse_f)
saveRDS(muse_f_summary, file.path(DATA_DERIVED_DIR, "muse_focused_summary.rds"))

muse_hand <- summarize_muse_hand_coding(muse_f)
saveRDS(muse_hand, file.path(DATA_DERIVED_DIR, "muse_hand_coding_summary.rds"))

# 6. Multi-instrument validation against 300-image hand-coding audit ---
consensus_df <- build_consensus_panel(panel, followup, muse_q)
val_summary <- summarize_validation(hand_df, consensus_df)
saveRDS(val_summary, file.path(DATA_DERIVED_DIR, "validation_summary.rds"))
message("Validation against 300-image hand-coding audit:")
print(as.data.frame(dplyr::mutate(val_summary, dplyr::across(where(is.double), \(x) round(x, 2)))))

consensus_summary <- summarize_consensus_cities(consensus_df)
saveRDS(consensus_summary, file.path(DATA_DERIVED_DIR, "consensus_summary.rds"))
message("Three-city majority-vote consensus (>=2 of 3):")
print(as.data.frame(dplyr::mutate(consensus_summary, dplyr::across(where(is.double), \(x) round(x, 1)))))
