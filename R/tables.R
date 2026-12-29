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
