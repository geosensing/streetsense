# Descriptive summaries and OLS models reproducing the original analysis.

INCOME_QUINTILE_LABELS <- c("5k_12k", "12k_17k", "17_23k", "23k_29k", "29k_83k")

summarize_road_conditions <- function(panel) {
  panel |>
    dplyr::mutate(city = factor(.data$city, levels = CITY_ORDER)) |>
    dplyr::summarize(
      n_obs = dplyr::n(),
      dplyr::across(dplyr::all_of(OUTCOME_COLUMNS), mean),
      .by = "city"
    ) |>
    dplyr::arrange(.data$city) |>
    dplyr::mutate(city = as.character(.data$city))
}

estimate_road_type_models <- function(panel) {
  model_df <- panel |>
    dplyr::mutate(
      osm_type = stats::relevel(factor(.data$osm_type), ref = "tertiary"),
      city = stats::relevel(factor(.data$city), ref = "wayne")
    )

  fits <- lapply(c("potholes", "cracks"), function(outcome) {
    fml <- stats::as.formula(paste(outcome, "~ osm_type + city"))
    fit <- stats::lm(fml, data = model_df)
    broom::tidy(fit) |>
      dplyr::filter(.data$term != "(Intercept)") |>
      dplyr::transmute(
        outcome = outcome,
        term = .data$term,
        coef = .data$estimate,
        se = .data$std.error,
        n_obs = stats::nobs(fit)
      )
  })
  dplyr::bind_rows(fits)
}

estimate_wayne_income_models <- function(wayne_panel) {
  complete <- wayne_panel |>
    dplyr::select("UsTract2010_AcsIncomePerCapita", "potholes", "cracks") |>
    tidyr::drop_na()

  breaks <- stats::quantile(
    complete$UsTract2010_AcsIncomePerCapita,
    probs = seq(0, 1, by = 0.2),
    type = 7
  )
  complete <- complete |>
    dplyr::mutate(
      quintile = cut(
        .data$UsTract2010_AcsIncomePerCapita,
        breaks = breaks,
        include.lowest = TRUE,
        labels = INCOME_QUINTILE_LABELS
      )
    )

  fits <- lapply(c("potholes", "cracks"), function(outcome) {
    fml <- stats::as.formula(paste(outcome, "~ quintile"))
    fit <- stats::lm(fml, data = complete)
    broom::tidy(fit) |>
      dplyr::filter(.data$term != "(Intercept)") |>
      dplyr::transmute(
        outcome = outcome,
        quintile = stringr::str_remove(.data$term, "^quintile"),
        coef = .data$estimate,
        se = .data$std.error,
        n_obs = stats::nobs(fit)
      )
  })
  dplyr::bind_rows(fits)
}
