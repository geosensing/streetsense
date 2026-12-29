# Descriptive summaries, OLS models, and validation helpers for Street Sense.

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

cohen_kappa <- function(a, b) {
  po <- mean(a == b)
  pe <- mean(a) * mean(b) + (1 - mean(a)) * (1 - mean(b))
  if (pe >= 1) {
    return(0)
  }
  (po - pe) / (1 - pe)
}

build_consensus_panel <- function(panel_2018, followup_2019, muse_q) {
  p18 <- panel_2018 |>
    dplyr::filter(.data$city %in% FOLLOWUP_ORDER) |>
    dplyr::mutate(idx = as.integer(stringr::str_extract(.data$url_img0, "[0-9]+(?=[.]jpg)"))) |>
    dplyr::select(
      "city", "idx", "url_img0",
      p18 = "potholes", c18 = "cracks", m18 = "clear_road_markings",
      l18 = "litter", s18 = "paved_sidewalk"
    )

  p19 <- followup_2019 |>
    dplyr::summarize(
      p19 = mean(.data$potholes) >= 0.5,
      c19 = mean(.data$cracks) >= 0.5,
      m19 = mean(.data$clear_road_markings) >= 0.5,
      l19 = mean(.data$litter) >= 0.5,
      s19 = mean(.data$paved_sidewalk) >= 0.5,
      .by = c("city", "url_img0")
    )

  mq <- muse_q |>
    dplyr::filter(.data$city %in% FOLLOWUP_ORDER, .data$image_available) |>
    dplyr::select(
      "city",
      url_img0 = "image",
      pm = "potholes", cm = "cracks", mm = "clear_road_markings",
      lm = "litter", sm = "paved_sidewalk"
    )

  p18 |>
    dplyr::inner_join(p19, by = c("city", "url_img0")) |>
    dplyr::inner_join(mq, by = c("city", "url_img0")) |>
    dplyr::mutate(
      p_maj = (.data$p18 + .data$p19 + .data$pm) >= 2,
      c_maj = (.data$c18 + .data$c19 + .data$cm) >= 2,
      m_maj = (.data$m18 + .data$m19 + .data$mm) >= 2,
      l_maj = (.data$l18 + .data$l19 + .data$lm) >= 2,
      s_maj = (.data$s18 + .data$s19 + .data$sm) >= 2
    )
}

summarize_validation <- function(hand_df, consensus_df) {
  joined <- dplyr::inner_join(hand_df, consensus_df, by = c("city", "idx"))
  specs <- list(
    list(label = "Clear markings", k = "clear_road_markings", a18 = "m18", a19 = "m19", am = "mm", maj = "m_maj"),
    list(label = "Paved sidewalk", k = "paved_sidewalk", a18 = "s18", a19 = "s19", am = "sm", maj = "s_maj"),
    list(label = "Litter", k = "litter", a18 = "l18", a19 = "l19", am = "lm", maj = "l_maj"),
    list(label = "Cracks", k = "cracks", a18 = "c18", a19 = "c19", am = "cm", maj = "c_maj"),
    list(label = "Potholes", k = "potholes", a18 = "p18", a19 = "p19", am = "pm", maj = "p_maj")
  )
  rows <- lapply(specs, function(sp) {
    k <- joined[[sp$k]]
    a18 <- joined[[sp$a18]]
    a19 <- joined[[sp$a19]]
    am <- joined[[sp$am]]
    maj <- joined[[sp$maj]]
    ok <- !is.na(k) & !is.na(a18) & !is.na(a19) & !is.na(am) & !is.na(maj)
    k <- k[ok]
    a18 <- a18[ok]
    a19 <- a19[ok]
    am <- am[ok]
    maj <- maj[ok]
    dplyr::tibble(
      feature = sp$label,
      n_images = length(k),
      hand_pct = 100 * mean(k),
      agree_2018 = 100 * mean(k == a18),
      kappa_2018 = cohen_kappa(k, a18),
      agree_2019 = 100 * mean(k == a19),
      kappa_2019 = cohen_kappa(k, a19),
      agree_muse = 100 * mean(k == am),
      kappa_muse = cohen_kappa(k, am),
      agree_maj = 100 * mean(k == maj),
      kappa_maj = cohen_kappa(k, maj)
    )
  })
  dplyr::bind_rows(rows)
}

summarize_consensus_cities <- function(consensus_df) {
  consensus_df |>
    dplyr::mutate(city = factor(.data$city, levels = FOLLOWUP_ORDER)) |>
    dplyr::summarize(
      n_views = dplyr::n(),
      potholes = 100 * mean(.data$p_maj),
      cracks = 100 * mean(.data$c_maj),
      clear_markings = 100 * mean(.data$m_maj),
      litter = 100 * mean(.data$l_maj),
      paved_sidewalk = 100 * mean(.data$s_maj),
      .by = "city"
    ) |>
    dplyr::arrange(.data$city) |>
    dplyr::mutate(city = as.character(.data$city))
}
