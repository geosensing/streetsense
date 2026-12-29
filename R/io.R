# Load and recode raw Street View metadata and MTurk coding exports.

COL_ROAD_FEATURES <- "Answer.Does the road have any...?"
COL_MARKINGS <- "Answer.If there are any road markings are they clear?"
COL_SURROUNDINGS <- "Answer.Do you see any of the following?"

load_coverage_summary <- function() {
  rows <- lapply(COVERAGE_ORDER, function(site) {
    src <- COVERAGE_SOURCES[[site]]
    sampled <- readr::read_csv(src$sample, show_col_types = FALSE)
    meta <- readr::read_csv(src$metadata, show_col_types = FALSE)
    dplyr::tibble(
      city = site,
      sampled_starts = nrow(sampled),
      gsv_matches = nrow(meta),
      unique_panoramas = dplyr::n_distinct(meta$pano_id),
      coverage_pct = 100 * nrow(meta) / nrow(sampled)
    )
  })
  dplyr::bind_rows(rows)
}

recode_mturk_answers <- function(df) {
  road_features <- df[[COL_ROAD_FEATURES]]
  markings <- df[[COL_MARKINGS]]
  surroundings <- df[[COL_SURROUNDINGS]]

  df |>
    dplyr::mutate(
      potholes = !is.na(road_features) & stringr::str_detect(road_features, "Potholes"),
      cracks = !is.na(road_features) & stringr::str_detect(road_features, "Cracks"),
      clear_road_markings = !is.na(markings) & markings == "Yes",
      roads_w_markings = !is.na(markings) & stringr::str_detect(markings, "Yes|No"),
      litter = !is.na(surroundings) & stringr::str_detect(surroundings, "Litter"),
      paved_sidewalk = !is.na(surroundings) & stringr::str_detect(surroundings, "sidewalk")
    )
}

load_city_survey <- function(city, metadata_path = NULL, mturk_path = NULL) {
  sources <- CITY_SOURCES[[city]]
  meta <- readr::read_csv(
    metadata_path %||% sources$metadata,
    show_col_types = FALSE
  )
  mturk <- readr::read_csv(
    mturk_path %||% sources$mturk,
    show_col_types = FALSE
  ) |>
    dplyr::filter(.data$AssignmentStatus != "Rejected")

  meta |>
    dplyr::left_join(
      mturk,
      by = c("url_img0" = "Input.url_img0"),
      relationship = "many-to-many"
    ) |>
    recode_mturk_answers() |>
    dplyr::mutate(city = city) |>
    dplyr::select(
      "city",
      "url_img0",
      "osm_type",
      "date",
      dplyr::all_of(OUTCOME_COLUMNS)
    )
}

load_all_cities <- function() {
  lapply(CITY_ORDER, load_city_survey) |>
    dplyr::bind_rows()
}

load_wayne_income <- function(askgeo_path = NULL, mturk_path = NULL) {
  wayne_meta <- readr::read_csv(
    askgeo_path %||% WAYNE_ASKGEO_PATH,
    show_col_types = FALSE
  )
  wayne_mturk <- readr::read_csv(
    mturk_path %||% CITY_SOURCES$wayne$mturk,
    show_col_types = FALSE
  ) |>
    dplyr::filter(.data$AssignmentStatus != "Rejected")

  wayne_meta |>
    dplyr::left_join(
      wayne_mturk,
      by = c("url_img0" = "Input.url_img0"),
      relationship = "many-to-many"
    ) |>
    recode_mturk_answers() |>
    dplyr::select(
      "url_img0",
      "osm_type",
      "date",
      "WorkerId",
      "UsTract2010_GeoId",
      "UsTract2010_AcsIncomePerCapita",
      dplyr::all_of(OUTCOME_COLUMNS)
    )
}

read_jsonl <- function(path) {
  con <- file(path, open = "r")
  on.exit(close(con), add = TRUE)
  jsonlite::stream_in(con, verbose = FALSE) |>
    dplyr::as_tibble()
}

load_muse_questionnaire <- function(path = NULL) {
  read_jsonl(path %||% MUSE_QUESTIONNAIRE_PATH) |>
    dplyr::mutate(
      city = ifelse(.data$city == "wayne2", "wayne", .data$city),
      clear_road_markings = !is.na(.data$clear_markings) & .data$clear_markings == "Yes",
      roads_w_markings = !is.na(.data$clear_markings) & .data$clear_markings %in% c("Yes", "No")
    ) |>
    dplyr::select(
      "city",
      "start_id",
      "image",
      "sha256",
      "image_available",
      "potholes",
      "cracks",
      "clear_road_markings",
      "roads_w_markings",
      "litter",
      "paved_sidewalk"
    )
}

load_muse_focused <- function(matched_path = NULL, ratings_path = NULL) {
  matched <- read_jsonl(matched_path %||% MUSE_MATCHED_PATH)
  ratings <- read_jsonl(ratings_path %||% MUSE_RATINGS_PATH) |>
    dplyr::select("sha256", "pothole", "litter", "pothole_reason", "litter_reason")

  dplyr::left_join(matched, ratings, by = "sha256")
}

has_box_label <- function(json_vec, label) {
  vapply(json_vec, function(raw) {
    if (is.na(raw) || !nzchar(raw)) {
      return(FALSE)
    }
    boxes <- jsonlite::fromJSON(raw)
    is.data.frame(boxes) && "label" %in% names(boxes) && any(boxes$label == label)
  }, logical(1))
}

load_followup_2019 <- function() {
  frames <- lapply(FOLLOWUP_ORDER, function(city) {
    raw <- readr::read_csv(FOLLOWUP_SOURCES[[city]], show_col_types = FALSE) |>
      dplyr::filter(!is.na(.data$WorkerId), .data$AssignmentStatus != "Rejected")

    dplyr::tibble(
      city = city,
      url_img0 = raw[["Input.url_img0"]],
      potholes = has_box_label(raw[["Answer.annotatedResult.boundingBoxes"]], "Pothole"),
      cracks = has_box_label(raw[["Answer.annotatedResult.boundingBoxes"]], "Crack"),
      clear_road_markings = as.logical(raw[["Answer.radios.clear"]]),
      litter = as.logical(raw[["Answer.Do you see any of the following?.Litter"]]),
      paved_sidewalk = as.logical(raw[["Answer.Do you see any of the following?.A paved sidewalk"]])
    )
  })
  dplyr::bind_rows(frames)
}

load_hand_coding <- function() {
  frames <- lapply(FOLLOWUP_ORDER, function(city) {
    raw <- readr::read_csv(
      HAND_CODING_SOURCES[[city]],
      show_col_types = FALSE,
      name_repair = "minimal"
    )
    dplyr::tibble(
      city = city,
      idx = suppressWarnings(as.integer(raw[["url"]])),
      potholes = raw[["pothole"]] == 1,
      cracks = raw[["cracks"]] == 1,
      clear_road_markings = raw[["clear markings"]] == 1,
      litter = raw[["Litter"]] == 1,
      paved_sidewalk = raw[["sidewalk"]] == 1
    ) |>
      dplyr::filter(!is.na(.data$idx))
  })
  dplyr::bind_rows(frames)
}
