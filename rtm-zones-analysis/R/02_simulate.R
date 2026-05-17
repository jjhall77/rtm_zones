# =============================================================================
# 02_simulate.R — Retrospective summer-zone selection-and-revert simulation
#
# For each (target year Y, lookback spec, outcome):
#   1. Aggregate incident counts in lookback window by census block.
#   2. Pick top blocks by count (ties: smaller area first) until cumulative
#      area >= 12 sq mi -- those are the simulated "zones" for summer Y.
#   3. Compare incidents in those zones during target summer (Y/6/1-9/30)
#      vs prior summer (Y-1/6/1-9/30); same comparison citywide.
#   4. RTM gap = zone_pct_chg - city_pct_chg.
#
# Writes:
#   output/data/results_long.csv             one row per (year x spec x outcome)
#   output/data/summary_means.csv            mean / median across all years
#   output/data/summary_means_2015_2023.csv  mean / median, focal window
#   output/cache/results_long.rds            same as above, cached for plots
# =============================================================================

source(here::here("R", "00_setup.R"))

violent     <- readRDS(file.path(CACHE_DIR, "violent_street_blocks.rds"))
shootings   <- readRDS(file.path(CACHE_DIR, "shootings_blocks.rds"))
blocks_area <- readRDS(file.path(CACHE_DIR, "blocks_area.rds"))
setkey(blocks_area, GEOID)

# ---- Window definitions (return c(start, end)) ------------------------------
# All three windows end just before the target summer begins, so the score
# used to PICK zones never overlaps the period we MEASURE the drop on.
# (Otherwise we'd be selecting on the dependent variable.)
window_for_spec <- function(spec, Y) {
  jun1 <- as.Date(sprintf("%d-06-01", Y))
  switch(spec,
    one_year     = c(jun1 - 365,     jun1 - 1),
    three_year   = c(jun1 - 365 * 3, jun1 - 1),
    prior_summer = c(as.Date(sprintf("%d-06-01", Y - 1)),
                     as.Date(sprintf("%d-09-30", Y - 1)))
  )
}

# ---- Zone selection ---------------------------------------------------------
# Rank blocks by lookback count (desc), break ties by smaller area first so
# denser blocks win. Cumulative-sum the areas and stop at the first block
# that pushes the running total past 12 sq mi. The result is the set of
# blocks that a 12-sq-mi "top by spike" program would have picked for Y.
pick_zones <- function(dt_block_counts, target_area = ZONE_AREA_SQMI) {
  z <- merge(dt_block_counts[N > 0], blocks_area, by = "GEOID")
  setorder(z, -N, area_sq_mi)
  z[, cum_area := cumsum(area_sq_mi)]
  cutoff <- which(z$cum_area >= target_area)
  if (length(cutoff) == 0) return(z)            # not enough data; take all
  z[seq_len(min(cutoff))]
}

counts_in_window <- function(dt, start, end) {
  dt[date >= start & date <= end, .(N = .N), by = GEOID]
}

# Runs one (year x spec x outcome) cell of the grid. Target summer is always
# Jun 1 - Sep 30 of Y; baseline is the same calendar window in Y-1, so
# seasonality cancels out of the zone-vs-city comparison.
simulate_one <- function(dt, outcome_name, Y, spec) {
  w <- window_for_spec(spec, Y)
  cnts <- counts_in_window(dt, w[1], w[2])
  if (nrow(cnts) == 0) return(NULL)
  zones <- pick_zones(cnts)

  tgt_start <- as.Date(sprintf("%d-06-01", Y))
  tgt_end   <- as.Date(sprintf("%d-09-30", Y))
  bas_start <- as.Date(sprintf("%d-06-01", Y - 1))
  bas_end   <- as.Date(sprintf("%d-09-30", Y - 1))

  in_tgt <- dt[date >= tgt_start & date <= tgt_end]
  in_bas <- dt[date >= bas_start & date <= bas_end]
  zg <- zones$GEOID

  data.table(
    outcome              = outcome_name,
    spec                 = spec,
    target_year          = Y,
    lookback_start       = w[1],
    lookback_end         = w[2],
    n_zone_blocks        = nrow(zones),
    zone_area_sq_mi      = sum(zones$area_sq_mi),
    lookback_zone_count  = sum(zones$N),
    lookback_total_count = sum(cnts$N),
    zone_baseline        = sum(in_bas$GEOID %in% zg),
    zone_target          = sum(in_tgt$GEOID %in% zg),
    city_baseline        = nrow(in_bas),
    city_target          = nrow(in_tgt)
  )
}

run_grid <- function(dt, outcome_name) {
  rbindlist(lapply(TARGET_YEARS, function(Y)
    rbindlist(lapply(SPEC_NAMES, function(s) simulate_one(dt, outcome_name, Y, s)))
  ))
}

message("Simulating violent street crime...")
res_v <- run_grid(violent, "violent_street")
message("Simulating shootings...")
res_s <- run_grid(shootings, "shootings")
results <- rbind(res_v, res_s)

# ---- Derived columns --------------------------------------------------------
# rtm_gap_pct is the headline figure: the gap between the zone-only change
# and the citywide change, in proportion points. Negative = zones fell more
# than the city. This is what NYPD's press releases implicitly report as
# evidence of deployment effect, and what selection alone also produces.
results[, zone_pct_chg        := (zone_target - zone_baseline) / zone_baseline]
results[, city_pct_chg        := (city_target - city_baseline) / city_baseline]
results[, rtm_gap_pct         := zone_pct_chg - city_pct_chg]
results[, zone_share_baseline := zone_baseline / city_baseline]
results[, zone_share_target   := zone_target / city_target]
results[, zone_lookback_share := lookback_zone_count / lookback_total_count]

setcolorder(results, c("outcome", "spec", "target_year",
                       "lookback_start", "lookback_end",
                       "n_zone_blocks", "zone_area_sq_mi",
                       "lookback_zone_count", "lookback_total_count",
                       "zone_lookback_share",
                       "zone_baseline", "zone_target",
                       "city_baseline", "city_target",
                       "zone_pct_chg", "city_pct_chg", "rtm_gap_pct",
                       "zone_share_baseline", "zone_share_target"))

fwrite(results,  file.path(CSV_DIR, "results_long.csv"))
saveRDS(results, file.path(CACHE_DIR, "results_long.rds"))

# ---- Summary tables ---------------------------------------------------------
summarize_window <- function(dt) {
  dt[, .(
    n_years         = .N,
    mean_zone_chg   = round(mean(zone_pct_chg, na.rm = TRUE) * 100, 1),
    mean_city_chg   = round(mean(city_pct_chg, na.rm = TRUE) * 100, 1),
    mean_rtm_gap    = round(mean(rtm_gap_pct,  na.rm = TRUE) * 100, 1),
    median_rtm_gap  = round(median(rtm_gap_pct, na.rm = TRUE) * 100, 1),
    share_zone_below_city = round(mean(rtm_gap_pct < 0, na.rm = TRUE) * 100, 1)
  ), by = .(outcome, spec)][order(outcome, spec)]
}

fwrite(summarize_window(results),
       file.path(CSV_DIR, "summary_means.csv"))
fwrite(summarize_window(results[target_year %in% 2015:2023]),
       file.path(CSV_DIR, "summary_means_2015_2023.csv"))

message(glue("Wrote {nrow(results)} rows to results_long.csv"))
print(summarize_window(results))
cat("\n--- Focal window 2015-2023 ---\n")
print(summarize_window(results[target_year %in% 2015:2023]))
