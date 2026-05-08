# rtm-zones-analysis

Reproducible R pipeline for the Vital City explainer **"The Drop That Was
Already There"**. Tests whether the within-zone drops NYPD reports for its
Violence Reduction Zones are larger than what selection-and-revert
(regression to the mean) alone would produce, on the same NYC census-block
geography, with no deployment at all.

## What's here

```
rtm-zones-analysis/
├── R/
│   ├── 00_setup.R              Paths, constants, theme, packages
│   ├── 01_load.R               Load NYPD complaints + shootings,
│   │                           spatial-join to NYC 2020 census blocks
│   ├── 02_simulate.R           For each (year x lookback x outcome): rank
│   │                           blocks by lookback count, take top blocks
│   │                           until cumulative area = 12 sq mi, compare
│   │                           summer-Y to summer-(Y-1) zone-vs-citywide
│   ├── 03_figures.R            Three article figures + per-figure designer
│   │                           CSVs (Vital City house style downstream)
│   ├── 04_narrative_numbers.R  One programmatic statement per "from-our-
│   │                           work" claim in the article (fact-check
│   │                           artifact)
│   ├── 05_impact_areas.R       Operation Impact phase footprints from the
│   │                           historical NYPD shapefiles (1-22)
│   └── run_all.R               Convenience: source 01 -> 05 in order
├── data/                       gitignored — see data/README.md for inputs
├── output/
│   ├── figures/                tracked PNGs
│   ├── data/                   tracked CSVs (per-figure + summaries +
│   │                           narrative_numbers.txt)
│   └── cache/                  gitignored RDS pipeline cache
├── .gitignore
├── README.md
└── rtm-zones-analysis.Rproj
```

## Inputs (place in `data/` — see `data/README.md`)

- NYPD complaint historic + YTD CSVs (NYC Open Data)
- NYPD shootings CSV (NYC Open Data)
- NYC 2020 census blocks shapefile (NYC DCP, shoreline-clipped, EPSG:2263)
- Optional: Operation Impact phase shapefiles for `05_impact_areas.R`

The data folder is gitignored. Drop these files in locally before running.

## Running the pipeline

From the project root, in R / RStudio:

```r
source("R/run_all.R")
```

Or step by step:

```r
source("R/01_load.R")          # ~few minutes — reads ~2 GB of CSVs
source("R/02_simulate.R")      # ~30 seconds
source("R/03_figures.R")       # ~10 seconds
source("R/05_impact_areas.R")  # ~5 seconds (skipped if shapefiles absent)
source("R/04_narrative_numbers.R")  # prints + writes narrative_numbers.txt
```

Once `01_load.R` has been run once, the RDS cache in `output/cache/` lets
all later steps run cheaply without re-reading the raw CSVs.

## Outputs

### Figures (`output/figures/`)

- `fig1_hero.png` — year-by-year zone-vs-city change, 2010-2025, both
  outcomes.
- `fig2_2020.png` — 2020 acid test: even when citywide shootings rose 150%,
  selected blocks still fell, across all three lookback specs.
- `fig3_claims_vs_sim.png` — NYPD's published 2025 zone-vs-citywide gaps
  alongside the simulated mechanical gaps from selection alone.

### Designer CSVs (`output/data/`)

One CSV per figure — Paul (the Vital City designer) can rebuild the
charts in house style without re-running the pipeline:

- `fig1_year_series.csv`        one row per (year x outcome x series)
- `fig2_2020.csv`               one row per (outcome x lookback x series)
- `fig3_claims_vs_sim.csv`      one row per (outcome x source)

Plus the long-format simulation export and dictionary:

- `simulation_full.csv`               full results, one row per (year x spec x outcome)
- `simulation_full_dictionary.csv`    column descriptions

### Summaries (`output/data/`)

- `summary_means.csv`               2010-2025, mean zone / city / gap by outcome x spec
- `summary_means_2015_2023.csv`     focal window: end of Operation Impact through
                                    launch year of current Violence Reduction Zones
- `impact_phase_areas.csv`          per-phase Operation Impact footprint
- `narrative_numbers.txt`           every "from-our-work" claim regenerated as a sentence

## Method (one paragraph)

NYPD has not published the algorithm behind its Violence Reduction Zones.
The simulation does **not** try to replicate it. Instead it applies a simple,
transparent rule any place-based selection-on-prior-counts program could be
using: rank census blocks by their incident count in a lookback window, take
the top blocks until cumulative area reaches 12 square miles (the steady-state
zone footprint NYPD reports from 2025 on), and compare those blocks during
summer Y to summer (Y-1). The mechanical drop comes from the act of selection
itself, whatever the ranking function. Three lookback windows are tested (3
years, 1 year, prior summer alone) across two outcomes (shootings; outdoor
murder + robbery + felony assault).

## Sources

- NYPD Complaint Data Historic + Current (NYC Open Data)
- NYPD Shooting Incident Data (NYC Open Data)
- NYC 2020 Census Blocks (NYC Department of City Planning)
- Operation Impact phase shapefiles (NYPD via FOIL — historical)
- NYPD press releases: PR007 (May 2026), PR015 (Oct 2025), PR010 (Jun 2025),
  PR008 (Apr 2025), PR006 (Feb 2025), PR001 (Jan 2026)
- Tisch, *State of the NYPD*, January 2025
- MacDonald, Fagan, Geller (2016), "Effects of local police surges on crime
  and arrests in NYC," *PLOS ONE*

## Reproducibility notes

- Required packages: `tidyverse`, `data.table`, `lubridate`, `sf`, `here`,
  `janitor`, `scales`, `glue`. Tested on R 4.5+.
- Source CRSes vary across the Operation Impact shapefiles (NAD27, NAD83,
  UTM 18N, NY State Plane). All are reprojected to EPSG:2263 before
  measuring; one phase has mixed 2D/3D geometries that are recovered with
  `st_zm(drop = TRUE)`.
- Citywide totals exclude transit (jurisdiction code 1) and non-outdoor
  premises; outcomes are restricted to the felony violent street categories
  in NYPD's reporting framework (KY_CD 101 / 105 / 106 = murder, robbery,
  felony assault) and shootings.
