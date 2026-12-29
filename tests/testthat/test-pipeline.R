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

testthat::test_that("generated tables are included without hand-rolled tabulars", {
  cov_df <- readRDS(file.path(DATA_DERIVED_DIR, "coverage_summary.rds"))
  summary_df <- readRDS(file.path(DATA_DERIVED_DIR, "road_conditions_summary.rds"))

  cov_table <- paste(readLines(file.path(TABS_DIR, "coverage.tex"), warn = FALSE), collapse = "\n")
  ms_table <- paste(readLines(file.path(TABS_DIR, "road_conditions.tex"), warn = FALSE), collapse = "\n")
  slides_table <- paste(
    readLines(file.path(TABS_DIR, "road_conditions_slides.tex"), warn = FALSE),
    collapse = "\n"
  )

  testthat::expect_equal(cov_table, tab_coverage(cov_df))
  testthat::expect_equal(ms_table, tab_road_conditions(summary_df))
  testthat::expect_equal(slides_table, tab_road_conditions_slides(summary_df))

  ms_src <- paste(readLines(file.path(MS_DIR, "street_sense.tex"), warn = FALSE), collapse = "\n")
  present_src <- paste(readLines(file.path(PRESENT_DIR, "streetsense.tex"), warn = FALSE), collapse = "\n")

  testthat::expect_true(grepl("\\\\input\\{\\.\\./tabs/coverage\\.tex\\}", ms_src))
  testthat::expect_true(grepl("\\\\input\\{\\.\\./tabs/road_conditions\\.tex\\}", ms_src))
  testthat::expect_false(grepl("\\\\begin\\{tabular\\}", ms_src))
  testthat::expect_true(grepl("\\\\input\\{\\.\\./tabs/road_conditions_slides\\.tex\\}", present_src))
  testthat::expect_false(grepl("\\\\begin\\{tabular\\}\\{\\@\\{\\}lllllll\\@\\{\\}\\}", present_src))
})
