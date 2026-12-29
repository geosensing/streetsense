# 03_tables.R
# Generate booktabs LaTeX table fragments from derived estimation outputs.
#
# Outputs:
#   tabs/road_conditions.tex          (included in ms/street_sense.tex)
#   tabs/road_conditions_slides.tex   (included in present/streetsense.tex)

source(file.path("R", "config.R"))
source(file.path("R", "tables.R"))

write_atomic <- function(path, content) {
  tmp <- paste0(path, ".tmp")
  writeLines(content, tmp, useBytes = TRUE)
  invisible(file.rename(tmp, path))
}

# 1. Read derived summary ---
dir.create(TABS_DIR, recursive = TRUE, showWarnings = FALSE)
summary_df <- readRDS(file.path(DATA_DERIVED_DIR, "road_conditions_summary.rds"))

# 2. Export manuscript table ---
ms_tex <- tab_road_conditions(summary_df)
ms_path <- file.path(TABS_DIR, "road_conditions.tex")
write_atomic(ms_path, ms_tex)
message("Wrote ", ms_path)

# 3. Export Beamer slide table ---
slides_tex <- tab_road_conditions_slides(summary_df)
slides_path <- file.path(TABS_DIR, "road_conditions_slides.tex")
write_atomic(slides_path, slides_tex)
message("Wrote ", slides_path)
