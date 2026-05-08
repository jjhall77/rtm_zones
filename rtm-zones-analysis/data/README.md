# `data/` — local inputs (gitignored)

This folder is excluded from version control. Drop the following files in here
locally to run the pipeline end-to-end.

## Required for `01_load.R`

NYPD complaint and shooting data from NYC Open Data:

- `NYPD_Complaint_Data_Historic_*.csv` — historic complaints through latest year
  (NYC OpenData: "NYPD Complaint Data Historic"). Large file (~2 GB).
- `NYPD_Complaint_Data_Current*.csv` — year-to-date complaints
  (NYC OpenData: "NYPD Complaint Data Current (Year To Date)").
- `NYPD_Shootings_*.csv` — shooting incidents
  (NYC OpenData: "NYPD Shooting Incident Data (Historic)" + Year-To-Date).

Census blocks (NYC Department of City Planning):

- `nycb2020_25d/nycb2020.shp` (and sidecar `.dbf`/`.prj`/`.shx`) — NYC 2020
  census blocks, shoreline-clipped, EPSG:2263. Place the unzipped folder so
  the shapefile sits at `data/nycb2020_25d/nycb2020.shp`.

## Optional for `05_impact_areas.R`

Operation Impact zone shapefiles (historical, NYPD via FOIL):

- `Operation_Impact_Zones/SHP_Files/IMPACT XX Region_region.{shp,dbf,shx,prj}`
  for phases 1–22.

If absent, `05_impact_areas.R` skips the per-phase computation and the
narrative numbers script reuses the cached values previously written to
`output/data/impact_phase_areas.csv`.
