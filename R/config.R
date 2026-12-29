# Project paths and dataset registry for Street Sense.

DATA_RAW_DIR <- file.path("data", "raw")
DATA_DERIVED_DIR <- file.path("data", "derived")
TABS_DIR <- "tabs"
FIGS_DIR <- "figs"
MS_DIR <- "ms"
PRESENT_DIR <- "present"

CITY_ORDER <- c("bangkok", "jakarta", "lagos", "wayne")
FOLLOWUP_ORDER <- c("bangkok", "jakarta", "lagos")
COVERAGE_ORDER <- c("bangkok", "dhaka", "jakarta", "lagos", "wayne")

CITY_LABELS <- c(
  bangkok = "Bangkok",
  dhaka = "Dhaka",
  jakarta = "Jakarta",
  lagos = "Lagos",
  wayne = "Wayne"
)

COVERAGE_SOURCES <- list(
  bangkok = list(
    sample = file.path(DATA_RAW_DIR, "geo_sample_out", "bangkok-roads-s1k.csv"),
    metadata = file.path(DATA_RAW_DIR, "google_street_view_metadata", "bangkok.csv")
  ),
  dhaka = list(
    sample = file.path(DATA_RAW_DIR, "geo_sample_out", "dhaka-roads-s1k.csv"),
    metadata = file.path(DATA_RAW_DIR, "google_street_view_metadata", "dhaka.csv")
  ),
  jakarta = list(
    sample = file.path(DATA_RAW_DIR, "geo_sample_out", "jakarta-roads-s1k.csv"),
    metadata = file.path(DATA_RAW_DIR, "google_street_view_metadata", "jakarta.csv")
  ),
  lagos = list(
    sample = file.path(DATA_RAW_DIR, "geo_sample_out", "lagos-roads-s1k.csv"),
    metadata = file.path(DATA_RAW_DIR, "google_street_view_metadata", "lagos.csv")
  ),
  wayne = list(
    sample = file.path(DATA_RAW_DIR, "geo_sample_out", "wayne2-roads-s5k.csv"),
    metadata = file.path(DATA_RAW_DIR, "google_street_view_metadata", "wayne2.csv")
  )
)

CITY_SOURCES <- list(
  bangkok = list(
    metadata = file.path(DATA_RAW_DIR, "google_street_view_metadata", "bangkok.csv"),
    mturk = file.path(DATA_RAW_DIR, "mturk", "bangkok_mturk_2018_06_02.csv")
  ),
  jakarta = list(
    metadata = file.path(DATA_RAW_DIR, "google_street_view_metadata", "jakarta.csv"),
    mturk = file.path(DATA_RAW_DIR, "mturk", "jakarta_2_mturk_14_06_18.csv")
  ),
  lagos = list(
    metadata = file.path(DATA_RAW_DIR, "google_street_view_metadata", "lagos.csv"),
    mturk = file.path(DATA_RAW_DIR, "mturk", "lagos_mturk_2018_06_08.csv")
  ),
  wayne = list(
    metadata = file.path(DATA_RAW_DIR, "google_street_view_metadata", "wayne2.csv"),
    mturk = file.path(DATA_RAW_DIR, "mturk", "wayne_mturk_2018_06_11_18.csv")
  )
)

JAKARTA_FIRST_SURVEY_PATH <- file.path(
  DATA_RAW_DIR,
  "mturk",
  "jakarta_mturk_2018_06_02.csv"
)

FOLLOWUP_SOURCES <- list(
  bangkok = file.path(DATA_RAW_DIR, "mturk_new", "bangkok_mturk_2019_03_11.csv"),
  jakarta = file.path(DATA_RAW_DIR, "mturk_new", "jakarta_mturk_2019_02_22.csv"),
  lagos = file.path(DATA_RAW_DIR, "mturk_new", "lagos_mturk_2019_03_19.csv")
)

HAND_CODING_SOURCES <- list(
  bangkok = file.path(DATA_RAW_DIR, "ko", "ko_bangkok.csv"),
  jakarta = file.path(DATA_RAW_DIR, "ko", "ko_jakarta.csv"),
  lagos = file.path(DATA_RAW_DIR, "ko", "ko_lagos.csv")
)

WAYNE_ASKGEO_PATH <- file.path(
  DATA_RAW_DIR,
  "google_street_view_metadata",
  "wayne2-askgeo.csv"
)

MUSE_QUESTIONNAIRE_PATH <- file.path(DATA_RAW_DIR, "muse", "questionnaire.jsonl")
MUSE_MATCHED_PATH <- file.path(DATA_RAW_DIR, "muse", "matched_images.jsonl")
MUSE_RATINGS_PATH <- file.path(DATA_RAW_DIR, "muse", "ratings.jsonl")

OUTCOME_COLUMNS <- c(
  "potholes",
  "cracks",
  "clear_road_markings",
  "roads_w_markings",
  "litter",
  "paved_sidewalk"
)
