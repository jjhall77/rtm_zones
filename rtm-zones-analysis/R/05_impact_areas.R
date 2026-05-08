# =============================================================================
# 05_impact_areas.R — Operation Impact iteration footprint analysis
#
# Reads the historical Operation Impact shapefiles (one per phase, 1-22) and
# computes per-iteration zone count + total area in square miles. Source CRSes
# vary across phases (NAD27, NAD83, UTM 18N, NY State Plane); all are
# reprojected to EPSG:2263 before measuring.
#
# Produces:
#   output/data/impact_phase_areas.csv  one row per Impact phase
#
# Inputs (must be placed locally in data/, gitignored):
#   data/Operation_Impact_Zones/SHP_Files/IMPACT XX Region_region.shp  (1-22)
# Or any nested folder containing the same shapefiles. We glob recursively.
# If no shapefiles are found, we keep any existing CSV in place and exit.
# =============================================================================

source(here::here("R", "00_setup.R"))

shp_root <- file.path(DATA_DIR, "Operation_Impact_Zones")
shp_files <- list.files(shp_root, pattern = "^IMPACT\\s+\\d{2}.*\\.shp$",
                        recursive = TRUE, full.names = TRUE)

if (length(shp_files) == 0) {
  message("No Operation Impact shapefiles found under ", shp_root, ".")
  message("Skipping per-phase area computation; ",
          "the existing impact_phase_areas.csv (if present) will be reused.")
  invisible(NULL)
} else {
  message("Found ", length(shp_files), " Impact shapefile(s); computing areas.")

  read_one <- function(f) {
    z <- tryCatch(st_read(f, quiet = TRUE), error = function(e) NULL)
    if (is.null(z) || is.na(st_crs(z))) {
      return(data.table(file = basename(f), n_zones = NA_integer_,
                        area_sqmi = NA_real_))
    }
    a <- tryCatch({
      z2 <- suppressWarnings(st_zm(z, drop = TRUE))     # drop Z if mixed 2D/3D
      z2 <- suppressWarnings(st_transform(z2, 2263))
      as.numeric(sum(st_area(z2))) / SQFT_PER_SQMI
    }, error = function(e) NA_real_)
    data.table(file = basename(f),
               n_zones = nrow(z),
               area_sqmi = if (is.na(a)) NA else round(a, 3))
  }

  out <- rbindlist(lapply(shp_files, read_one))
  out[, phase := as.integer(str_extract(file, "(?<=IMPACT\\s)\\d{2}"))]
  setorder(out, phase, file)

  # Pick one canonical row per phase. Preference order:
  #   1) `IMPACT XX Region_region.shp`           (the standard name)
  #   2) `IMPACT XX Region_<datestamp>.shp`      (e.g., phase 22's 072514 file)
  #   3) any other shapefile matching the phase  (e.g., `ImpactXX_region.shp`)
  out[, pref := fcase(
    str_detect(file, "^IMPACT\\s\\d{2}\\sRegion_region\\.shp$"),  1L,
    str_detect(file, "^IMPACT\\s\\d{2}\\sRegion_\\d{6}\\.shp$"),  2L,
    default = 3L
  )]
  setorder(out, phase, pref)
  canonical <- out[, .SD[1L], by = phase][, .(phase, file, n_zones, area_sqmi)]

  fwrite(out,       file.path(CSV_DIR, "impact_phase_areas_raw.csv"))
  fwrite(canonical, file.path(CSV_DIR, "impact_phase_areas.csv"))

  cat("\nPer-phase canonical footprint (sq mi):\n")
  print(canonical)
  cat(sprintf("\nMean: %.2f sq mi   Median: %.2f sq mi   Range: %.2f - %.2f\n",
              mean(canonical$area_sqmi, na.rm = TRUE),
              median(canonical$area_sqmi, na.rm = TRUE),
              min(canonical$area_sqmi,    na.rm = TRUE),
              max(canonical$area_sqmi,    na.rm = TRUE)))
  cat(sprintf("Zones per phase: mean %.1f, median %.0f, range %d - %d\n",
              mean(canonical$n_zones, na.rm = TRUE),
              median(canonical$n_zones, na.rm = TRUE),
              min(canonical$n_zones,    na.rm = TRUE),
              max(canonical$n_zones,    na.rm = TRUE)))
}
