root <- normalizePath(file.path("..", ".."), mustWork = TRUE)
old_wd <- setwd(root)
on.exit(setwd(old_wd), add = TRUE)

source(file.path("R", "config.R"))
source(file.path("R", "io.R"))
source(file.path("R", "analysis.R"))
source(file.path("R", "tables.R"))

testthat::test_that("road-condition summary reproduces Table 1", {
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

testthat::test_that("OLS models return expected term counts", {
  panel <- readRDS(file.path(DATA_DERIVED_DIR, "road_conditions_panel.rds"))
  wayne <- readRDS(file.path(DATA_DERIVED_DIR, "wayne_income_panel.rds"))

  road_models <- estimate_road_type_models(panel)
  wayne_models <- estimate_wayne_income_models(wayne)

  testthat::expect_equal(nrow(road_models), 12L)
  testthat::expect_equal(nrow(wayne_models), 8L)
})

testthat::test_that("generated tables are included without hand-rolled tabulars", {
  summary_df <- readRDS(file.path(DATA_DERIVED_DIR, "road_conditions_summary.rds"))
  ms_table <- paste(
    readLines(file.path(TABS_DIR, "road_conditions.tex"), warn = FALSE),
    collapse = "\n"
  )
  slides_table <- paste(
    readLines(file.path(TABS_DIR, "road_conditions_slides.tex"), warn = FALSE),
    collapse = "\n"
  )

  testthat::expect_equal(ms_table, tab_road_conditions(summary_df))
  testthat::expect_equal(slides_table, tab_road_conditions_slides(summary_df))

  ms_src <- paste(
    readLines(file.path(MS_DIR, "street_sense.tex"), warn = FALSE),
    collapse = "\n"
  )
  present_src <- paste(
    readLines(file.path(PRESENT_DIR, "streetsense.tex"), warn = FALSE),
    collapse = "\n"
  )

  testthat::expect_true(grepl("\\\\input\\{\\.\\./tabs/road_conditions\\.tex\\}", ms_src))
  testthat::expect_false(grepl("\\\\begin\\{tabular\\}", ms_src))
  testthat::expect_true(grepl("\\\\input\\{\\.\\./tabs/road_conditions_slides\\.tex\\}", present_src))
  testthat::expect_false(grepl("\\\\begin\\{tabular\\}\\{\\@\\{\\}lllllll\\@\\{\\}\\}", present_src))
})
