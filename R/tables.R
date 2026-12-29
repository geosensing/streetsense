# Generate booktabs LaTeX table fragments via kableExtra::kbl().

fmt_prop <- function(x) {
  formatted <- sprintf("%.2f", x)
  sub("^0\\.", ".", formatted)
}

tab_road_conditions <- function(summary_df) {
  display <- dplyr::tibble(
    city = summary_df$city,
    potholes = fmt_prop(summary_df$potholes),
    cracks = fmt_prop(summary_df$cracks),
    `clear road markings` = fmt_prop(summary_df$clear_road_markings),
    `roads w/ markings` = fmt_prop(summary_df$roads_w_markings),
    litter = fmt_prop(summary_df$litter),
    `paved sidewalk` = fmt_prop(summary_df$paved_sidewalk)
  )

  knitr::kable(
    display,
    format = "latex",
    booktabs = TRUE,
    escape = FALSE,
    linesep = "",
    align = "lllllll"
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
