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

assign_income_quintiles <- function(wayne_panel) {
  complete <- wayne_panel |>
    dplyr::filter(!is.na(.data$UsTract2010_AcsIncomePerCapita))
  breaks <- stats::quantile(
    complete$UsTract2010_AcsIncomePerCapita,
    probs = seq(0, 1, by = 0.2),
    type = 7
  )
  complete |>
    dplyr::mutate(
      quintile = cut(
        .data$UsTract2010_AcsIncomePerCapita,
        breaks = breaks,
        include.lowest = TRUE,
        labels = INCOME_QUINTILE_LABELS
      )
    )
}

estimate_wayne_income_models <- function(wayne_panel) {
  complete <- assign_income_quintiles(wayne_panel)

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

summarize_wayne_income <- function(wayne_panel) {
  complete <- assign_income_quintiles(wayne_panel) |>
    dplyr::mutate(
      potholes_num = as.numeric(.data$potholes),
      cracks_num = as.numeric(.data$cracks)
    )

  fit_pot <- fixest::feols(
    potholes_num ~ quintile,
    data = complete,
    vcov = ~ UsTract2010_GeoId + WorkerId
  )
  fit_crk <- fixest::feols(
    cracks_num ~ quintile,
    data = complete,
    vcov = ~ UsTract2010_GeoId + WorkerId
  )

  pot_tbl <- fixest::coeftable(fit_pot)
  crk_tbl <- fixest::coeftable(fit_crk)
  terms <- paste0("quintile", INCOME_QUINTILE_LABELS[-1])

  complete |>
    dplyr::summarize(
      n_starts = dplyr::n(),
      pothole_flags = sum(.data$potholes),
      pothole_share = mean(.data$potholes),
      crack_flags = sum(.data$cracks),
      crack_share = mean(.data$cracks),
      .by = "quintile"
    ) |>
    dplyr::arrange(.data$quintile) |>
    dplyr::mutate(
      pothole_diff = c(NA_real_, unname(pot_tbl[terms, 1])),
      pothole_se = c(NA_real_, unname(pot_tbl[terms, 2])),
      crack_diff = c(NA_real_, unname(crk_tbl[terms, 1])),
      crack_se = c(NA_real_, unname(crk_tbl[terms, 2]))
    )
}

wayne_clustered_contrast <- function(wayne_panel) {
  complete <- assign_income_quintiles(wayne_panel) |>
    dplyr::mutate(potholes_num = as.numeric(.data$potholes))
  fit <- fixest::feols(
    potholes_num ~ quintile,
    data = complete,
    vcov = ~ UsTract2010_GeoId + WorkerId
  )
  term <- "quintile29k_83k"
  est <- unname(stats::coef(fit)[term])
  se <- unname(sqrt(diag(stats::vcov(fit)))[term])
  ci <- as.numeric(stats::confint(fit)[term, ])
  dplyr::tibble(
    contrast = "Q5 - Q1",
    diff_pp = 100 * est,
    se_pp = 100 * se,
    ci_low_pp = 100 * ci[1],
    ci_high_pp = 100 * ci[2],
    n_starts = nrow(complete),
    n_tracts = dplyr::n_distinct(complete$UsTract2010_GeoId),
    n_workers = dplyr::n_distinct(complete$WorkerId)
  )
}

summarize_muse_questionnaire <- function(muse_q) {
  muse_q |>
    dplyr::filter(.data$image_available) |>
    dplyr::mutate(city = factor(.data$city, levels = COVERAGE_ORDER)) |>
    dplyr::summarize(
      n_views = dplyr::n(),
      dplyr::across(dplyr::all_of(OUTCOME_COLUMNS), \(x) 100 * mean(x)),
      .by = "city"
    ) |>
    dplyr::arrange(.data$city) |>
    dplyr::mutate(city = as.character(.data$city))
}

summarize_muse_focused <- function(muse_f) {
  rows <- lapply(c("jakarta", "lagos"), function(place) {
    sub_df <- muse_f[muse_f$city == place, ]
    dplyr::tibble(
      city = place,
      feature = c("Potholes", "Litter"),
      starts = nrow(sub_df),
      mturk_2018_pct = c(
        100 * mean(sub_df$pothole_2018),
        100 * mean(sub_df$litter_2018)
      ),
      muse_yes_pct = c(
        100 * mean(sub_df$pothole == "yes"),
        100 * mean(sub_df$litter == "yes")
      ),
      muse_unclear_pct = c(
        100 * mean(sub_df$pothole == "unclear"),
        100 * mean(sub_df$litter == "unclear")
      )
    )
  })
  dplyr::bind_rows(rows)
}

summarize_muse_hand_coding <- function(muse_f) {
  features <- list(
    list(name = "Potholes", hand_col = "pothole_hand", muse_col = "pothole"),
    list(name = "Litter", hand_col = "litter_hand", muse_col = "litter")
  )
  rows <- lapply(features, function(feat) {
    hand_val <- muse_f[[feat$hand_col]]
    muse_val <- muse_f[[feat$muse_col]]
    keep <- !is.na(hand_val)
    pos <- keep & hand_val == 1
    neg <- keep & hand_val == 2
    dplyr::tibble(
      feature = feat$name,
      n_hand = sum(keep),
      hand_pos = sum(pos),
      muse_yes_on_pos = sum(pos & muse_val == "yes"),
      muse_unclear_on_pos = sum(pos & muse_val == "unclear"),
      muse_no_on_pos = sum(pos & muse_val == "no"),
      hand_neg = sum(neg),
      muse_yes_on_neg = sum(neg & muse_val == "yes"),
      muse_unclear_on_neg = sum(neg & muse_val == "unclear"),
      muse_no_on_neg = sum(neg & muse_val == "no")
    )
  })
  dplyr::bind_rows(rows)
}
