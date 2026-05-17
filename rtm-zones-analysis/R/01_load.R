# =============================================================================
# 01_load.R — Load NYPD complaint + shooting CSVs, spatial-join to NYC blocks
#
# Inputs (must be placed in data/ — see data/README.md):
#   data/NYPD_Complaint_Data_Historic_*.csv
#   data/NYPD_Complaint_Data_Current*.csv
#   data/NYPD_Shootings_*.csv
#   data/nycb2020_25d/nycb2020.shp
#
# Writes (cache, gitignored):
#   output/cache/blocks_area.rds
#   output/cache/violent_street_blocks.rds
#   output/cache/shootings_blocks.rds
#
# WARNING: The historic complaint CSV is ~2 GB; this step takes several minutes.
# =============================================================================

source(here::here("R", "00_setup.R"))

# ---- Census blocks ----------------------------------------------------------
# Shoreline-clipped 2020 blocks (so block areas reflect actual land, not water).
# Reproject to EPSG:2263 (NY State Plane, feet) so we can measure area in sq ft
# and spatial-join against NYPD's state-plane coordinates without further conversion.
message("Loading census blocks...")
blocks_path <- file.path(DATA_DIR, "nycb2020_25d", "nycb2020.shp")
if (!file.exists(blocks_path)) {
  stop("Missing ", blocks_path, ". See data/README.md for input setup.")
}
blocks_sf <- st_read(blocks_path, quiet = TRUE) |>
  st_transform(2263) |>
  mutate(area_sq_mi = as.numeric(st_area(geometry)) / SQFT_PER_SQMI) |>
  select(GEOID, area_sq_mi)

blocks_dt <- as.data.table(st_drop_geometry(blocks_sf))
saveRDS(blocks_dt, file.path(CACHE_DIR, "blocks_area.rds"))
message(glue("  {nrow(blocks_sf)} blocks, ",
             "{round(sum(blocks_sf$area_sq_mi), 1)} sq mi total"))

# ---- Complaints (KY_CD 101 / 105 / 106, outdoor only) -----------------------
# Historic file covers through the prior full year; YTD file covers Jan-1 of
# current year onward. Combining both gives complete coverage up to the
# extract date.
message("Loading complaints...")
hist_files <- list.files(DATA_DIR, pattern = "NYPD_Complaint_Data_Historic.*\\.csv$",
                         full.names = TRUE)
ytd_files  <- list.files(DATA_DIR, pattern = "NYPD_Complaint_Data_Current.*\\.csv$",
                         full.names = TRUE)
if (length(hist_files) == 0) stop("No NYPD_Complaint_Data_Historic CSV in data/.")

cols_needed <- c("RPT_DT", "KY_CD", "X_COORD_CD", "Y_COORD_CD",
                 "JURISDICTION_CODE", "LOC_OF_OCCUR_DESC", "PREM_TYP_DESC")

read_cmp <- function(f) {
  dt <- fread(f, select = cols_needed,
              na.strings = c("", "NA", "(null)", "NULL"))
  setnames(dt, tolower(names(dt)))
  dt
}

cmp <- rbindlist(lapply(c(hist_files, ytd_files), read_cmp), fill = TRUE)
message(glue("  Raw complaint rows: {comma(nrow(cmp))}"))

# Keep only the felony violent-street categories that match how NYPD scopes
# its zone "major crime" reporting. KY_CD 101 = murder, 105 = robbery,
# 106 = felony assault. Some CSV exports embed commas in numeric fields, so
# strip those before coercing.
cmp[, ky_cd := as.numeric(str_remove_all(as.character(ky_cd), ","))]
cmp <- cmp[ky_cd %in% c(101, 105, 106)]
message(glue("  After ky_cd filter (101/105/106): {comma(nrow(cmp))}"))

# 2006-01-01 is the earliest date we need: a 3-year lookback for target
# year 2010 reaches back to June 2007, plus buffer.
cmp[, date := mdy(rpt_dt)]
cmp <- cmp[!is.na(date) &
           date >= as.Date("2006-01-01") &
           date <= as.Date("2025-12-31")]

# Transit jurisdiction (code 1) covers subway/PATH/etc. and is reported on a
# separate geography; including it would mis-attribute platform incidents to
# whatever block sits above the station.
cmp[, jurisdiction_code := suppressWarnings(as.numeric(jurisdiction_code))]
cmp <- cmp[is.na(jurisdiction_code) | jurisdiction_code != 1]

cmp[, x_coord_cd := suppressWarnings(as.numeric(str_remove_all(as.character(x_coord_cd), ",")))]
cmp[, y_coord_cd := suppressWarnings(as.numeric(str_remove_all(as.character(y_coord_cd), ",")))]
cmp <- cmp[!is.na(x_coord_cd) & x_coord_cd > 0 &
           !is.na(y_coord_cd) & y_coord_cd > 0]

# Outdoor filter: an incident counts as outdoor if EITHER the location
# descriptor OR the premise type matches our outdoor patterns (see 00_setup.R).
# Either field alone misses too many real street incidents.
cmp[, loc_of_occur_desc := toupper(coalesce(loc_of_occur_desc, ""))]
cmp[, prem_typ_desc     := toupper(coalesce(prem_typ_desc, ""))]
cmp[, is_outdoor := str_detect(loc_of_occur_desc, OUTSIDE_LOC_PATTERN) |
                     str_detect(prem_typ_desc, OUTSIDE_PREM_PATTERN)]
cmp <- cmp[is_outdoor == TRUE]
message(glue("  After outdoor + valid coords + non-transit: {comma(nrow(cmp))}"))

# Spatial join: assign each complaint to the census block containing its
# coordinates. left = FALSE drops complaints whose coordinates don't fall in
# any block (e.g., bad geocodes that land in the harbor).
message("Spatial join: complaints -> blocks...")
cmp_sf <- st_as_sf(cmp[, .(date, ky_cd, x_coord_cd, y_coord_cd)],
                   coords = c("x_coord_cd", "y_coord_cd"),
                   crs = 2263, remove = TRUE)
cmp_join <- st_join(cmp_sf, blocks_sf, join = st_within, left = FALSE)
cmp_dt   <- as.data.table(st_drop_geometry(cmp_join))[!is.na(GEOID)]
saveRDS(cmp_dt, file.path(CACHE_DIR, "violent_street_blocks.rds"))
message(glue("  Joined: {comma(nrow(cmp_dt))} rows"))

# ---- Shootings --------------------------------------------------------------
# Shooting incidents are a separate NYPD dataset, not a subset of complaints.
# No outdoor filter needed: the dataset is already incident-level shootings,
# nearly all of which occur in public space. No jurisdiction filter needed
# either — transit shootings are negligible and already excluded upstream.
message("Loading shootings...")
sht_files <- list.files(DATA_DIR, pattern = "NYPD_Shootings.*\\.csv$",
                        full.names = TRUE)
if (length(sht_files) == 0) stop("No NYPD_Shootings CSV in data/.")
sht <- fread(sht_files[1], select = c("OCCUR_DATE", "X_COORD_CD", "Y_COORD_CD"))
setnames(sht, tolower(names(sht)))

sht[, date := mdy(occur_date)]
sht <- sht[!is.na(date)]
sht[, x_coord_cd := suppressWarnings(as.numeric(str_remove_all(as.character(x_coord_cd), ",")))]
sht[, y_coord_cd := suppressWarnings(as.numeric(str_remove_all(as.character(y_coord_cd), ",")))]
sht <- sht[!is.na(x_coord_cd) & x_coord_cd > 0 &
           !is.na(y_coord_cd) & y_coord_cd > 0]

sht_sf <- st_as_sf(sht[, .(date, x_coord_cd, y_coord_cd)],
                   coords = c("x_coord_cd", "y_coord_cd"),
                   crs = 2263, remove = TRUE)
sht_join <- st_join(sht_sf, blocks_sf, join = st_within, left = FALSE)
sht_dt   <- as.data.table(st_drop_geometry(sht_join))[!is.na(GEOID)]
saveRDS(sht_dt, file.path(CACHE_DIR, "shootings_blocks.rds"))
message(glue("  Shootings joined: {comma(nrow(sht_dt))} rows"))

message("Done.")
