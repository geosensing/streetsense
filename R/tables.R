# Generate booktabs LaTeX table fragments via knitr::kable().

fmt_prop <- function(x) {
  formatted <- sprintf("%.2f", x)
  sub("^0\\.", ".", formatted)
}

fmt_int <- function(x) {
  formatC(as.integer(x), format = "d", big.mark = ",")
}

tab_coverage <- function(coverage_df) {
  display <- dplyr::tibble(
    Place = unname(CITY_LABELS[coverage_df$city]),
    Sampled = fmt_int(coverage_df$sampled_starts),
    `With imagery` = fmt_int(coverage_df$gsv_matches),
    `Unique panos` = fmt_int(coverage_df$unique_panoramas),
    `Coverage (\\%)` = sprintf("%.1f", coverage_df$coverage_pct)
  )

  knitr::kable(
    display,
    format = "latex",
    booktabs = TRUE,
    escape = FALSE,
    linesep = "",
    align = "lrrrr"
  ) |>
    as.character()
}

tab_road_conditions <- function(summary_df) {
  display <- dplyr::tibble(
    Place = unname(CITY_LABELS[summary_df$city]),
    N = fmt_int(summary_df$n_obs),
    Potholes = fmt_prop(summary_df$potholes),
    Cracks = fmt_prop(summary_df$cracks),
    `Clear markings` = fmt_prop(summary_df$clear_road_markings),
    Answered = fmt_prop(summary_df$roads_w_markings),
    Litter = fmt_prop(summary_df$litter),
    Sidewalk = fmt_prop(summary_df$paved_sidewalk)
  )

  knitr::kable(
    display,
    format = "latex",
    booktabs = TRUE,
    escape = FALSE,
    linesep = "",
    align = "lrrrrrrr"
  ) |>
    as.character()
}

tab_road_conditions_slides <- function(summary_df) {
  alert_cell <- function(cities, vals, target_city, slide_num) {
    formatted <- fmt_prop(vals)
    ifelse(
      cities == target_city,
      sprintf("\\alert<%d>{%s}", slide_num, formatted),
      formatted
    )
  }

  display <- dplyr::tibble(
    city = summary_df$city,
    potholes = alert_cell(summary_df$city, summary_df$potholes, "bangkok", 2L),
    cracks = alert_cell(summary_df$city, summary_df$cracks, "wayne", 4L),
    `clear markings` = alert_cell(
      summary_df$city,
      summary_df$clear_road_markings,
      "bangkok",
      2L
    ),
    litter = fmt_prop(summary_df$litter),
    `paved sidewalk` = alert_cell(
      summary_df$city,
      summary_df$paved_sidewalk,
      "lagos",
      3L
    )
  )

  knitr::kable(
    display,
    format = "latex",
    booktabs = TRUE,
    escape = FALSE,
    linesep = "",
    align = "llllll"
  ) |>
    as.character()
}

tab_muse_questionnaire <- function(muse_q_summary) {
  display <- dplyr::tibble(
    Place = unname(CITY_LABELS[muse_q_summary$city]),
    Views = fmt_int(muse_q_summary$n_views),
    Potholes = sprintf("%.1f", muse_q_summary$potholes),
    Cracks = sprintf("%.1f", muse_q_summary$cracks),
    `Clear markings` = sprintf("%.1f", muse_q_summary$clear_road_markings),
    Answered = sprintf("%.1f", muse_q_summary$roads_w_markings),
    Litter = sprintf("%.1f", muse_q_summary$litter),
    Sidewalk = sprintf("%.1f", muse_q_summary$paved_sidewalk)
  )

  knitr::kable(
    display,
    format = "latex",
    booktabs = TRUE,
    escape = FALSE,
    linesep = "",
    align = "lrrrrrrr"
  ) |>
    as.character()
}

tab_muse_focused <- function(muse_f_summary) {
  display <- dplyr::tibble(
    Place = unname(CITY_LABELS[muse_f_summary$city]),
    Feature = muse_f_summary$feature,
    Starts = fmt_int(muse_f_summary$starts),
    `2018 MTurk` = sprintf("%.1f", muse_f_summary$mturk_2018_pct),
    `Muse yes` = sprintf("%.1f", muse_f_summary$muse_yes_pct),
    `Muse unclear` = sprintf("%.1f", muse_f_summary$muse_unclear_pct)
  )

  knitr::kable(
    display,
    format = "latex",
    booktabs = TRUE,
    escape = FALSE,
    linesep = "",
    align = "llrrrr"
  ) |>
    as.character()
}

QUINTILE_LABELS <- c(
  `5k_12k` = "<\\$12k",
  `12k_17k` = "\\$12k--\\$17k",
  `17_23k` = "\\$17k--\\$23k",
  `23k_29k` = "\\$23k--\\$29k",
  `29k_83k` = "\\$29k--\\$83k"
)

fmt_diff_se <- function(diff, se) {
  vapply(seq_along(diff), function(i) {
    if (is.na(diff[i]) || is.na(se[i])) {
      return("---")
    }
    d_str <- sprintf("%+.3f", diff[i])
    d_str <- sub("^\\+0\\.", "+.", d_str)
    d_str <- sub("^-0\\.", "-.", d_str)
    s_str <- sub("^0\\.", ".", sprintf("%.3f", se[i]))
    sprintf("$%s$ (%s)", d_str, s_str)
  }, character(1))
}

tab_wayne_income <- function(wayne_summary) {
  display <- dplyr::tibble(
    `Tract income` = unname(QUINTILE_LABELS[as.character(wayne_summary$quintile)]),
    Starts = fmt_int(wayne_summary$n_starts),
    Potholes = fmt_prop(wayne_summary$pothole_share),
    `Diff. (SE)` = fmt_diff_se(wayne_summary$pothole_diff, wayne_summary$pothole_se),
    Cracks = fmt_prop(wayne_summary$crack_share),
    `Diff. (SE) ` = fmt_diff_se(wayne_summary$crack_diff, wayne_summary$crack_se)
  )

  knitr::kable(
    display,
    format = "latex",
    booktabs = TRUE,
    escape = FALSE,
    linesep = "",
    align = "lrrrrr"
  ) |>
    as.character()
}

fmt_agree_kappa <- function(agree_pct, kappa_val) {
  sprintf("%.1f\\%% (%.2f)", agree_pct, kappa_val)
}

tab_validation <- function(val_summary) {
  display <- dplyr::tibble(
    Feature = val_summary$feature,
    `Audit (\\%)` = sprintf("%.1f", val_summary$hand_pct),
    `2018 MTurk` = fmt_agree_kappa(val_summary$agree_2018, val_summary$kappa_2018),
    `2019 MTurk` = fmt_agree_kappa(val_summary$agree_2019, val_summary$kappa_2019),
    Muse = fmt_agree_kappa(val_summary$agree_muse, val_summary$kappa_muse),
    `Majority ($\\ge 2$/3)` = fmt_agree_kappa(val_summary$agree_maj, val_summary$kappa_maj)
  )

  knitr::kable(
    display,
    format = "latex",
    booktabs = TRUE,
    escape = FALSE,
    linesep = "",
    align = "lrrrrr"
  ) |>
    as.character()
}
