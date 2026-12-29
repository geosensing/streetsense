# 99_run_all.R
# Run the full Street Sense data preparation, estimation, and table pipeline.

pipeline <- c(
  file.path("scripts", "01_prepare_data.R"),
  file.path("scripts", "02_estimate.R"),
  file.path("scripts", "03_tables.R")
)

for (script in pipeline) {
  status <- system2("Rscript", script)
  if (!identical(status, 0L)) {
    stop("Pipeline failed at: ", script, call. = FALSE)
  }
}
