root <- normalizePath(file.path("..", ".."), mustWork = TRUE)
old_wd <- setwd(root)
on.exit(setwd(old_wd), add = TRUE)

source(file.path("R", "config.R"))
source(file.path("R", "io.R"))
source(file.path("R", "analysis.R"))
source(file.path("R", "tables.R"))

testthat::test_that("coverage counts match raw OSM and GSV metadata CSVs", {
  cov <- readRDS(file.path(DATA_DERIVED_DIR, "coverage_summary.rds"))
  expected_matches <- c(
    bangkok = 999L,
    dhaka = 246L,
    jakarta = 978L,
    lagos = 872L,
    wayne = 4828L
  )
  actual <- stats::setNames(cov$gsv_matches, cov$city)
  testthat::expect_equal(actual[names(expected_matches)], expected_matches)
})

testthat::test_that("road-condition summary matches raw MTurk exports", {
  panel <- readRDS(file.path(DATA_DERIVED_DIR, "road_conditions_panel.rds"))
  summary_df <- summarize_road_conditions(panel)

  expected <- list(
    bangkok = c(0.06, 0.24, 0.81, 0.98, 0.06, 0.51),
    jakarta = c(0.23, 0.44, 0.34, 0.97, 0.21, 0.49),
    lagos = c(0.06, 0.20, 0.23, 0.95, 0.15, 0.30),
    wayne = c(0.07, 0.62, 0.60, 0.90, 0.09, 0.67)
  )

  for (city in names(expected)) {
    row <- summary_df[summary_df$city == city, OUTCOME_COLUMNS]
    actual <- round(as.numeric(row[1, ]), 2)
    testthat::expect_equal(actual, expected[[city]], info = city)
  }
})

testthat::test_that("road-type pothole OLS contrasts are negative vs tertiary", {
  panel <- readRDS(file.path(DATA_DERIVED_DIR, "road_conditions_panel.rds"))
  road_models <- estimate_road_type_models(panel)
  potholes <- road_models[road_models$outcome == "potholes", ]
  coefs <- stats::setNames(round(potholes$coef, 2), potholes$term)

  testthat::expect_equal(unname(coefs["osm_typeprimary"]), -0.03)
  testthat::expect_equal(unname(coefs["osm_typesecondary"]), -0.01)
  testthat::expect_equal(unname(coefs["osm_typetrunk"]), -0.05)
  testthat::expect_equal(unname(coefs["cityjakarta"]), 0.16)
})

testthat::test_that("first Jakarta survey shows clarity response rate is not markings share", {
  j1 <- readr::read_csv(JAKARTA_FIRST_SURVEY_PATH, show_col_types = FALSE) |>
    dplyr::filter(.data$AssignmentStatus != "Rejected")
  j2 <- readr::read_csv(CITY_SOURCES$jakarta$mturk, show_col_types = FALSE) |>
    dplyr::filter(.data$AssignmentStatus != "Rejected")

  joined <- dplyr::inner_join(
    dplyr::select(j1, url = "Input.url_img0", q1 = "Answer.Are the lane markings clear?"),
    dplyr::select(j2, url = "Input.url_img0", q2 = "Answer.If there are any road markings are they clear?"),
    by = "url",
    relationship = "many-to-many"
  )
  no_markings <- joined[!is.na(joined$q1) & joined$q1 == "There are no lane markings", ]
  testthat::expect_equal(nrow(no_markings), 451L)
  testthat::expect_equal(sum(is.na(no_markings$q2)), 24L)
  testthat::expect_equal(sum(!is.na(no_markings$q2) & no_markings$q2 == "No"), 382L)
  testthat::expect_equal(sum(!is.na(no_markings$q2) & no_markings$q2 == "Yes"), 45L)
})

testthat::test_that("Muse summaries match saved JSONL outputs and hand coding", {
  muse_q <- readRDS(file.path(DATA_DERIVED_DIR, "muse_questionnaire_summary.rds"))
  muse_f <- readRDS(file.path(DATA_DERIVED_DIR, "muse_focused_summary.rds"))
  muse_hand <- readRDS(file.path(DATA_DERIVED_DIR, "muse_hand_coding_summary.rds"))

  testthat::expect_equal(sum(muse_q$n_views), 7914L)
  testthat::expect_equal(round(muse_q$paved_sidewalk[muse_q$city == "wayne"], 1), 67.4)
  testthat::expect_equal(round(muse_q$litter[muse_q$city == "lagos"], 1), 20.2)
  testthat::expect_equal(round(muse_q$litter[muse_q$city == "jakarta"], 1), 8.9)

  testthat::expect_equal(nrow(muse_f), 4L)
  testthat::expect_equal(
    muse_hand$muse_yes_on_pos[muse_hand$feature == "Potholes"],
    0L
  )
  testthat::expect_equal(
    muse_hand$muse_yes_on_pos[muse_hand$feature == "Litter"],
    22L
  )
})

testthat::test_that("Wayne quintile counts and two-way clustered CI match raw data", {
  w_sum <- readRDS(file.path(DATA_DERIVED_DIR, "wayne_income_summary.rds"))
  w_ci <- readRDS(file.path(DATA_DERIVED_DIR, "wayne_clustered_contrast.rds"))

  testthat::expect_equal(w_sum$n_starts, c(949L, 962L, 925L, 948L, 942L))
  testthat::expect_equal(w_sum$pothole_flags, c(78L, 74L, 60L, 54L, 59L))
  testthat::expect_equal(round(w_ci$diff_pp, 2), -1.96)
  testthat::expect_equal(round(w_ci$ci_low_pp, 2), -4.49)
  testthat::expect_equal(round(w_ci$ci_high_pp, 2), 0.58)
  testthat::expect_equal(w_ci$n_tracts, 594L)
  testthat::expect_equal(w_ci$n_workers, 67L)
})

testthat::test_that("validation against 300-image audit matches raw data", {
  val <- readRDS(file.path(DATA_DERIVED_DIR, "validation_summary.rds"))
  fu <- readRDS(file.path(DATA_DERIVED_DIR, "followup_2019_panel.rds"))

  testthat::expect_true(all(val$n_images == 300L))
  testthat::expect_equal(round(val$kappa_muse[val$feature == "Clear markings"], 2), 0.70)
  testthat::expect_equal(round(val$kappa_muse[val$feature == "Paved sidewalk"], 2), 0.66)
  testthat::expect_equal(round(val$kappa_muse[val$feature == "Litter"], 2), 0.55)
  testthat::expect_equal(round(val$kappa_muse[val$feature == "Cracks"], 2), 0.45)
  testthat::expect_equal(round(val$kappa_muse[val$feature == "Potholes"], 2), 0.00)

  by_img <- dplyr::summarize(
    fu,
    mean_pot = mean(.data$potholes),
    both_pot = sum(.data$potholes) == 2L,
    .by = c("city", "url_img0")
  )
  city_fu <- dplyr::summarize(
    by_img,
    mean_pct = round(100 * mean(.data$mean_pot), 1),
    both_pct = round(100 * mean(.data$both_pot), 1),
    .by = "city"
  )
  mean_map <- stats::setNames(city_fu$mean_pct, city_fu$city)
  both_map <- stats::setNames(city_fu$both_pct, city_fu$city)
  testthat::expect_equal(unname(mean_map[c("bangkok", "jakarta", "lagos")]), c(4.3, 7.3, 9.7))
  testthat::expect_equal(unname(both_map[c("bangkok", "jakarta", "lagos")]), c(0.5, 0.6, 3.2))
})

testthat::test_that("generated tables are included without hand-rolled tabulars", {
  cov_df <- readRDS(file.path(DATA_DERIVED_DIR, "coverage_summary.rds"))
  val_df <- readRDS(file.path(DATA_DERIVED_DIR, "validation_summary.rds"))
  summary_df <- readRDS(file.path(DATA_DERIVED_DIR, "road_conditions_summary.rds"))
  wayne_df <- readRDS(file.path(DATA_DERIVED_DIR, "wayne_income_summary.rds"))
  muse_q_df <- readRDS(file.path(DATA_DERIVED_DIR, "muse_questionnaire_summary.rds"))
  muse_f_df <- readRDS(file.path(DATA_DERIVED_DIR, "muse_focused_summary.rds"))

  cov_table <- paste(readLines(file.path(TABS_DIR, "coverage.tex"), warn = FALSE), collapse = "\n")
  val_table <- paste(readLines(file.path(TABS_DIR, "validation.tex"), warn = FALSE), collapse = "\n")
  ms_table <- paste(readLines(file.path(TABS_DIR, "road_conditions.tex"), warn = FALSE), collapse = "\n")
  wayne_table <- paste(readLines(file.path(TABS_DIR, "wayne_income.tex"), warn = FALSE), collapse = "\n")
  muse_q_table <- paste(readLines(file.path(TABS_DIR, "muse_questionnaire.tex"), warn = FALSE), collapse = "\n")
  muse_f_table <- paste(readLines(file.path(TABS_DIR, "muse_focused.tex"), warn = FALSE), collapse = "\n")
  slides_table <- paste(
    readLines(file.path(TABS_DIR, "road_conditions_slides.tex"), warn = FALSE),
    collapse = "\n"
  )

  testthat::expect_equal(cov_table, tab_coverage(cov_df))
  testthat::expect_equal(val_table, tab_validation(val_df))
  testthat::expect_equal(ms_table, tab_road_conditions(summary_df))
  testthat::expect_equal(wayne_table, tab_wayne_income(wayne_df))
  testthat::expect_equal(muse_q_table, tab_muse_questionnaire(muse_q_df))
  testthat::expect_equal(muse_f_table, tab_muse_focused(muse_f_df))
  testthat::expect_equal(slides_table, tab_road_conditions_slides(summary_df))

  ms_src <- paste(readLines(file.path(MS_DIR, "street_sense.tex"), warn = FALSE), collapse = "\n")
  present_src <- paste(readLines(file.path(PRESENT_DIR, "streetsense.tex"), warn = FALSE), collapse = "\n")

  testthat::expect_true(grepl("\\\\input\\{\\.\\./tabs/coverage\\.tex\\}", ms_src))
  testthat::expect_true(grepl("\\\\input\\{\\.\\./tabs/validation\\.tex\\}", ms_src))
  testthat::expect_true(grepl("\\\\input\\{\\.\\./tabs/road_conditions\\.tex\\}", ms_src))
  testthat::expect_true(grepl("\\\\input\\{\\.\\./tabs/wayne_income\\.tex\\}", ms_src))
  testthat::expect_true(grepl("\\\\input\\{\\.\\./tabs/muse_questionnaire\\.tex\\}", ms_src))
  testthat::expect_true(grepl("\\\\input\\{\\.\\./tabs/muse_focused\\.tex\\}", ms_src))
  testthat::expect_false(grepl("\\\\begin\\{tabular\\}", ms_src))
  testthat::expect_true(grepl("\\\\input\\{\\.\\./tabs/road_conditions_slides\\.tex\\}", present_src))
  testthat::expect_false(grepl("\\\\begin\\{tabular\\}\\{\\@\\{\\}lllllll\\@\\{\\}\\}", present_src))
})
