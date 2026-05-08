# =============================================================================
# 04_narrative_numbers.R — Programmatic statements for every number in the
# article that comes FROM OUR ANALYSIS (not from cited press releases).
#
# Run this any time the upstream simulation or shapefile inputs change. Every
# claim in the piece that we generate ourselves is regenerated here, with the
# computation visible inline. The script writes:
#
#   output/data/narrative_numbers.txt
#
# The text file is the canonical artifact for fact-checking. The console
# stream prints the same content.
#
# If a number you see here drifts from what's in the article, that is the bug.
# =============================================================================

source(here::here("R", "00_setup.R"))

results <- readRDS(file.path(CACHE_DIR, "results_long.rds"))
blocks  <- readRDS(file.path(CACHE_DIR, "blocks_area.rds"))

# Collect lines into a vector that we both print and write to file.
LINES <- character()
say <- function(...) {
  s <- paste0(...)
  LINES <<- c(LINES, s)
  cat(s, "\n", sep = "")
}
sec <- function(title) {
  say("")
  say(strrep("=", 78))
  say(title)
  say(strrep("=", 78))
}

sec("STUDY AREA")

n_blocks <- nrow(blocks)
nyc_area <- round(sum(blocks$area_sq_mi), 1)
say(sprintf(
  "ARTICLE CLAIM: \"New York City's 37,500 census blocks.\""))
say(sprintf(
  "  -> Computed: %s blocks covering %.1f sq mi.",
  format(n_blocks, big.mark = ","), nyc_area
))

zone_target <- ZONE_AREA_SQMI
say("")
say(sprintf(
  "ARTICLE CLAIM: \"stack them until the footprint hits about twelve square miles\""))
say(sprintf(
  "  -> Simulation parameter ZONE_AREA_SQMI = %d (matches the steady-state",
  zone_target))
say(sprintf(
  "     Violence Reduction Zones footprint reported by NYPD from 2025 onward)."))

# Mean zone size if NYPD's stated 70-72 zones cover ~12 sq mi:
say("")
say(sprintf(
  "ARTICLE CLAIM: \"Zones average about 0.17 square miles.\""))
say(sprintf(
  "  -> NYPD-stated 12 sq mi over 70-72 zones -> %.2f to %.2f sq mi each.",
  12 / 72, 12 / 70))

# ---- Operation Impact iteration footprint ----------------------------------
imp_path <- file.path(CSV_DIR, "impact_phase_areas.csv")
sec("OPERATION IMPACT (from 05_impact_areas.R)")
if (file.exists(imp_path)) {
  imp <- fread(imp_path)
  say(sprintf(
    "ARTICLE CLAIM: \"averaged about 25 zones across roughly six square miles in any given iteration.\""))
  say(sprintf(
    "  -> Across %d Impact phases (1-%d), zone count: mean %.1f, median %.0f, range %d-%d.",
    nrow(imp), max(imp$phase, na.rm = TRUE),
    mean(imp$n_zones, na.rm = TRUE), median(imp$n_zones, na.rm = TRUE),
    min(imp$n_zones, na.rm = TRUE), max(imp$n_zones, na.rm = TRUE)))
  say(sprintf(
    "  -> Iteration footprint: mean %.2f sq mi, median %.2f, range %.2f-%.2f.",
    mean(imp$area_sqmi, na.rm = TRUE),
    median(imp$area_sqmi, na.rm = TRUE),
    min(imp$area_sqmi,    na.rm = TRUE),
    max(imp$area_sqmi,    na.rm = TRUE)))
  say("")
  say(sprintf(
    "ARTICLE CLAIM: \"Last summer's plan covered 12 square miles, twice Impact's average of 6.\""))
  say(sprintf(
    "  -> Impact iteration mean = %.2f sq mi; current footprint = %d sq mi; ratio = %.2fx.",
    mean(imp$area_sqmi, na.rm = TRUE), zone_target,
    zone_target / mean(imp$area_sqmi, na.rm = TRUE)))
} else {
  say("  -> impact_phase_areas.csv not yet generated; run R/05_impact_areas.R first.")
}

# ---- Headline simulation numbers -------------------------------------------
sec("FOCAL WINDOW: 2015-2023 (9 summers)")

focal <- results[target_year %in% 2015:2023]
n_years_focal <- length(unique(focal$target_year))
say(sprintf(
  "ARTICLE CLAIM: \"the nine summers from 2015 through 2023.\""))
say(sprintf(
  "  -> Focal window has n_years = %d (%d through %d).",
  n_years_focal, min(focal$target_year), max(focal$target_year)))

mean_pct <- function(x) round(mean(x) * 100, 1)
gap_pct  <- function(z, c) round((mean(z) - mean(c)) * 100, 1)

# Shootings, prior-year lookback
sh_oy <- focal[outcome == "shootings" & spec == "one_year"]
sh_oy_zone <- mean_pct(sh_oy$zone_pct_chg)
sh_oy_city <- mean_pct(sh_oy$city_pct_chg)
sh_oy_gap  <- gap_pct(sh_oy$zone_pct_chg, sh_oy$city_pct_chg)

say("")
say(sprintf(
  "ARTICLE CLAIM: \"For shootings, picking blocks on the prior year's count produced an average drop of 76%%, even as citywide year-over-year shootings averaged a 6%% rise across the window. That is a gap of more than 80 percentage points.\""))
say(sprintf(
  "  -> Simulation, shootings, one-year lookback, 2015-2023:"))
say(sprintf(
  "       zone mean change = %+.1f%%, citywide mean change = %+.1f%%, gap = %+.1f pp.",
  sh_oy_zone, sh_oy_city, sh_oy_gap))

# Violent street, prior-year lookback
vs_oy <- focal[outcome == "violent_street" & spec == "one_year"]
vs_oy_zone <- mean_pct(vs_oy$zone_pct_chg)
vs_oy_city <- mean_pct(vs_oy$city_pct_chg)
vs_oy_gap  <- gap_pct(vs_oy$zone_pct_chg, vs_oy$city_pct_chg)

say("")
say(sprintf(
  "ARTICLE CLAIM: \"For outdoor street violence, the same selection produced an average drop of 32%%, against an average citywide rise of 2%%.\""))
say(sprintf(
  "  -> Simulation, violent street, one-year lookback, 2015-2023:"))
say(sprintf(
  "       zone mean change = %+.1f%%, citywide mean change = %+.1f%%, gap = %+.1f pp.",
  vs_oy_zone, vs_oy_city, vs_oy_gap))

# Prior-summer lookback (both outcomes)
sh_ps <- focal[outcome == "shootings" & spec == "prior_summer"]
vs_ps <- focal[outcome == "violent_street" & spec == "prior_summer"]
say("")
say(sprintf(
  "ARTICLE CLAIM: \"Picking on the prior summer alone, the narrowest window we tested, averaged a drop of 88%% for shootings and 55%% for street violence.\""))
say(sprintf(
  "  -> Simulation, prior-summer lookback, 2015-2023:"))
say(sprintf(
  "       shootings:      zone mean change = %+.1f%% (citywide %+.1f%%, gap %+.1f pp).",
  mean_pct(sh_ps$zone_pct_chg), mean_pct(sh_ps$city_pct_chg),
  gap_pct(sh_ps$zone_pct_chg, sh_ps$city_pct_chg)))
say(sprintf(
  "       violent street: zone mean change = %+.1f%% (citywide %+.1f%%, gap %+.1f pp).",
  mean_pct(vs_ps$zone_pct_chg), mean_pct(vs_ps$city_pct_chg),
  gap_pct(vs_ps$zone_pct_chg, vs_ps$city_pct_chg)))

# Share of years where zone < city
share_check <- focal[, .(share_below = mean(rtm_gap_pct < 0) * 100), by = .(outcome, spec)]
say("")
say(sprintf(
  "ARTICLE CLAIM: \"the simulated zones dropped much more than the city as a whole, every single year.\""))
say(sprintf(
  "  -> %% of (year x outcome x spec) cells in 2015-2023 with zone < city: %.0f%%.",
  mean(focal$rtm_gap_pct < 0) * 100))
say("       (One row per outcome x spec):")
for (i in seq_len(nrow(share_check))) {
  say(sprintf("         %-15s  %-13s  %5.0f%%",
              share_check$outcome[i], share_check$spec[i], share_check$share_below[i]))
}

# ---- 2020 acid test ---------------------------------------------------------
sec("2020 ACID TEST")

city_2020_shootings <- results[target_year == 2020 & outcome == "shootings" &
                                 spec == "one_year"]
city_pct_2020 <- round(city_2020_shootings$city_pct_chg * 100, 0)
say(sprintf(
  "ARTICLE CLAIM: \"New York's shootings increased 150%% compared to the summer of 2019.\""))
say(sprintf(
  "  -> Citywide summer shootings %d vs %d (%+.1f%%).",
  city_2020_shootings$city_baseline, city_2020_shootings$city_target,
  city_2020_shootings$city_pct_chg * 100))

zone_2020_oy <- results[target_year == 2020 & outcome == "shootings" &
                          spec == "one_year"]
zone_2020_ps <- results[target_year == 2020 & outcome == "shootings" &
                          spec == "prior_summer"]
say("")
say(sprintf(
  "ARTICLE CLAIM: \"Under a prior-year selection they fell 47%%; under a prior-summer selection, 80%%.\""))
say(sprintf(
  "  -> Simulation, summer 2020, shootings, blocks selected on prior year:    %+.1f%%.",
  zone_2020_oy$zone_pct_chg * 100))
say(sprintf(
  "  -> Simulation, summer 2020, shootings, blocks selected on prior summer:  %+.1f%%.",
  zone_2020_ps$zone_pct_chg * 100))

# Range across both outcomes for 2020
both_2020 <- results[target_year == 2020]
say("")
say(sprintf(
  "ARTICLE CLAIM: \"a 50- to 80-percent drop, it would have been hailed as a triumph.\""))
say(sprintf(
  "  -> Simulation, summer 2020, all outcome x spec combinations:"))
for (i in seq_len(nrow(both_2020))) {
  say(sprintf("        %-15s  %-13s  zone %+.1f%%   city %+.1f%%",
              both_2020$outcome[i], both_2020$spec[i],
              both_2020$zone_pct_chg[i] * 100,
              both_2020$city_pct_chg[i] * 100))
}

# ---- Mid-article: NYPD 2025 numbers vs simulated range ---------------------
sec("NYPD'S 2025 NUMBERS VS SIMULATED RANGE")

# We do NOT regenerate NYPD's reported numbers here (those are press-release
# figures, cited not derived). We just compute the GAP arithmetic that the
# article reports based on those NYPD numbers.

say(sprintf(
  "ARTICLE CLAIM: \"the September 2025 press update reported zone total crime down 18.3%% over the first four-plus months of the summer plan, against a year-end citywide major-crime drop of 3%%. That 15-point gap also falls well within the simulated range...\""))
say(sprintf(
  "  -> Arithmetic on NYPD's reported numbers: -18.3 - (-3.0) = %+.1f pp.",
  -18.3 - (-3.0)))
say(sprintf(
  "  -> Simulated mean violent-street gap (1-year lookback, 2015-2023):  %+.1f pp.",
  vs_oy_gap))
say(sprintf(
  "     Simulated mean violent-street gap (prior-summer lookback, 2015-2023):  %+.1f pp.",
  gap_pct(vs_ps$zone_pct_chg, vs_ps$city_pct_chg)))
say(sprintf(
  "     Simulated mean violent-street gap (3-year lookback, 2015-2023):  %+.1f pp.",
  {
    vs_3y <- focal[outcome == "violent_street" & spec == "three_year"]
    gap_pct(vs_3y$zone_pct_chg, vs_3y$city_pct_chg)
  }))
say("       (Reported -15 pp gap sits between 3-year and 1-year simulated gaps.)")

# School Safety Zones context (NYPD reports 53% / 75%+; simulation produces
# what for those lookbacks?)
say("")
say(sprintf(
  "ARTICLE CLAIM: \"The School Safety Zones... reported crime down 53%% and shooting incidents and victims each down more than 75%%... sit squarely inside what our simulation produces with no deployment at all, under both prior-year and prior-summer lookbacks.\""))
say(sprintf(
  "  -> Simulation, prior-year lookback, 2015-2023:"))
say(sprintf(
  "       shootings zone mean       %+.1f%%   (NYPD SSZ reports >-75%%)",
  mean_pct(sh_oy$zone_pct_chg)))
say(sprintf(
  "       violent street zone mean  %+.1f%%   (NYPD SSZ reports -53%%)",
  mean_pct(vs_oy$zone_pct_chg)))
say(sprintf(
  "  -> Simulation, prior-summer lookback, 2015-2023:"))
say(sprintf(
  "       shootings zone mean       %+.1f%%",
  mean_pct(sh_ps$zone_pct_chg)))
say(sprintf(
  "       violent street zone mean  %+.1f%%",
  mean_pct(vs_ps$zone_pct_chg)))

# ---- Write to file ---------------------------------------------------------
out_path <- file.path(CSV_DIR, "narrative_numbers.txt")
writeLines(LINES, out_path)
message("\nWrote ", out_path)
