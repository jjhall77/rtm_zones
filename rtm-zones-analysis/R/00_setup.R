# =============================================================================
# 00_setup.R — Libraries, paths, theme, constants
#
# Self-contained for this project. Sourced first by every numbered script.
# =============================================================================

suppressPackageStartupMessages({
  library(tidyverse)
  library(data.table)
  library(lubridate)
  library(sf)
  library(here)
  library(janitor)
  library(scales)
  library(glue)
})

# ---- Paths ------------------------------------------------------------------
PROJECT_DIR <- here::here()
DATA_DIR    <- file.path(PROJECT_DIR, "data")
OUT_DIR     <- file.path(PROJECT_DIR, "output")
FIG_DIR     <- file.path(OUT_DIR, "figures")
CSV_DIR     <- file.path(OUT_DIR, "data")
CACHE_DIR   <- file.path(OUT_DIR, "cache")

dir.create(FIG_DIR,   recursive = TRUE, showWarnings = FALSE)
dir.create(CSV_DIR,   recursive = TRUE, showWarnings = FALSE)
dir.create(CACHE_DIR, recursive = TRUE, showWarnings = FALSE)

# ---- Constants --------------------------------------------------------------
SQFT_PER_SQMI  <- 27878400
ZONE_AREA_SQMI <- 12              # match steady-state Violence Reduction Zones footprint
# 2010-2025 = the years we have summer comparisons for. A 3-year lookback for
# target year 2010 reaches back to 2007, inside our 2006+ complaint window.
TARGET_YEARS   <- 2010:2025
SPEC_NAMES     <- c("three_year", "one_year", "prior_summer")
SPEC_LABELS    <- c(three_year   = "3 yr lookback",
                    one_year     = "1 yr lookback",
                    prior_summer = "Prior summer only")
OUTCOME_LABELS <- c(shootings      = "Shootings",
                    violent_street = "Outdoor murder + robbery + felony assault")

# Outdoor filter: zone foot deployments target street-level activity, so we
# restrict the violent-street outcome to incidents whose location descriptor
# OR premise type matches one of these patterns. Either field alone is too
# noisy; the union catches park benches, sidewalks, transit station entrances,
# etc. without sweeping in apartments and stores.
OUTSIDE_LOC_PATTERN  <- "OUTSIDE|FRONT OF|OPPOSITE OF|REAR OF"
OUTSIDE_PREM_PATTERN <- paste0(
  "STREET|SIDEWALK|PARKING LOT|PARK|PLAYGROUND|BRIDGE|TUNNEL|",
  "HIGHWAY|TRANSIT|FERRY|BUS STOP|CEMETERY|OPEN AREA|",
  "MARINA|PIER|WATERFRONT|PUBLIC BUILDING|MAILBOX|ATM|",
  "TRAMWAY|GAS STATION|ABANDONED BUILDING|CONSTRUCTION SITE|",
  "OTHER OUTSIDE|OUTDOOR"
)

# ---- Vital City colors / theme ---------------------------------------------
VC_RED   <- "#A8322B"  # selected blocks
VC_BLUE  <- "#244E78"  # citywide
VC_GOLD  <- "#C7A24A"  # NYPD-claim accent in fig 3
VC_GREY  <- "#666666"
VC_LIGHT <- "#EFEAE0"  # subtle era band

theme_vc <- function() {
  ggplot2::theme_minimal(base_size = 11) %+replace%
    ggplot2::theme(
      plot.title = ggplot2::element_text(size = 12.5, face = "bold", hjust = 0,
                                          margin = ggplot2::margin(b = 4),
                                          lineheight = 1.2, color = "#1A1A1A"),
      plot.subtitle = ggplot2::element_text(size = 9.5, color = "#4A4A4A", hjust = 0,
                                             margin = ggplot2::margin(b = 12),
                                             lineheight = 1.3),
      plot.caption = ggplot2::element_text(size = 8, color = "#888888", hjust = 0,
                                            margin = ggplot2::margin(t = 10),
                                            lineheight = 1.2),
      plot.title.position   = "plot",
      plot.caption.position = "plot",
      plot.margin = ggplot2::margin(16, 16, 12, 16),
      panel.grid.major.y = ggplot2::element_line(color = "#E5E5E5", linewidth = 0.3),
      panel.grid.major.x = ggplot2::element_blank(),
      panel.grid.minor   = ggplot2::element_blank(),
      panel.background   = ggplot2::element_rect(fill = "white", color = NA),
      plot.background    = ggplot2::element_rect(fill = "white", color = NA),
      axis.title   = ggplot2::element_text(size = 9, color = "#4A4A4A"),
      axis.title.y = ggplot2::element_text(margin = ggplot2::margin(r = 8)),
      axis.title.x = ggplot2::element_blank(),
      axis.text    = ggplot2::element_text(size = 9, color = "#4A4A4A"),
      axis.line.x  = ggplot2::element_line(color = "#666666", linewidth = 0.3),
      axis.ticks.x = ggplot2::element_line(color = "#666666", linewidth = 0.3),
      axis.ticks.y = ggplot2::element_blank(),
      legend.position      = "top",
      legend.justification = "left",
      legend.title         = ggplot2::element_blank(),
      legend.text          = ggplot2::element_text(size = 9.5),
      legend.margin        = ggplot2::margin(b = -2),
      legend.key.size      = ggplot2::unit(0.9, "lines"),
      strip.text       = ggplot2::element_text(size = 10.5, face = "bold", hjust = 0,
                                                color = "#1A1A1A",
                                                margin = ggplot2::margin(b = 6, t = 4)),
      strip.background = ggplot2::element_blank()
    )
}

VC_SOURCE <- paste(
  "Source: NYPD complaint and shooting incident data via NYC Open Data,",
  "extract through 2025-12-31; NYC 2020 census blocks (shoreline-clipped).",
  "Calculation by author."
)

message("Setup loaded.")
