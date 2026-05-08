# =============================================================================
# run_all.R — End-to-end pipeline
#
# Order:
#   01_load.R           Build the cached block / complaint / shooting data.
#                       Slow (~few minutes; reads ~2 GB of NYPD CSVs).
#   02_simulate.R       Run the simulation grid; write results_long.csv +
#                       summary tables.
#   03_figures.R        Build figures + designer CSVs.
#   05_impact_areas.R   Compute Operation Impact iteration footprints.
#   04_narrative_numbers.R   Print + write every "from-our-work" statement.
# =============================================================================

here_R <- here::here("R")
source(file.path(here_R, "01_load.R"))
source(file.path(here_R, "02_simulate.R"))
source(file.path(here_R, "03_figures.R"))
source(file.path(here_R, "05_impact_areas.R"))
source(file.path(here_R, "04_narrative_numbers.R"))
message("All steps complete.")
