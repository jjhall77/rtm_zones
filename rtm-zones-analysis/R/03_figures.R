# =============================================================================
# 03_figures.R — Three Vital City figures + per-figure designer CSVs
#
# Each figure writes:
#   output/figures/<name>.png   — final PNG used in the article
#   output/data/<name>.csv      — designer-ready CSV (one row per series point)
#
# The designer (Paul) can rebuild the figures from the CSVs in Vital City house
# style without touching this code.
# =============================================================================

source(here::here("R", "00_setup.R"))

results <- readRDS(file.path(CACHE_DIR, "results_long.rds"))

# =============================================================================
# FIGURE 1 — Hero: year-by-year, 1-year lookback, two outcomes
# =============================================================================
fig1 <- results[spec == "one_year",
                .(target_year, outcome, zone_pct_chg, city_pct_chg)] |>
  melt(id.vars = c("target_year", "outcome"),
       measure.vars = c("zone_pct_chg", "city_pct_chg"),
       variable.name = "series", value.name = "pct_chg")

fig1[, series := fcase(
  series == "zone_pct_chg", "Top blocks selected on the prior year's count",
  series == "city_pct_chg", "All of New York City"
)]
fig1[, series := factor(series,
  levels = c("Top blocks selected on the prior year's count",
             "All of New York City"))]
fig1[, outcome_label := fcase(
  outcome == "shootings",      "Shootings",
  outcome == "violent_street", "Outdoor murder, robbery and felony assault"
)]
fig1[, outcome_label := factor(outcome_label,
  levels = c("Shootings", "Outdoor murder, robbery and felony assault"))]

# Three era bands: shaded periods are when a zone-style program was operating
# (Operation Impact through summer 2015; Violence Reduction Zones from May
# 2023). The white middle band is the no-zone-program gap. Era labels sit
# near the top of each panel; y values are panel-specific because shootings
# and violent-street outcomes have very different y-axis ranges.
eras <- data.frame(
  xmin  = c(2009.5, 2015.5, 2022.5),
  xmax  = c(2015.5, 2022.5, 2025.5),
  fill  = c(VC_LIGHT, "white", VC_LIGHT)
)
era_text <- rbind(
  data.frame(outcome_label = "Shootings",
             x = c(2012.5, 2019, 2024),
             y = c(1.75, 1.75, 1.75),
             label = c("Operation Impact (2003–2015)",
                       "No zone-style program",
                       "Violence Reduction\nZones (2023–)")),
  data.frame(outcome_label = "Outdoor murder, robbery and felony assault",
             x = c(2012.5, 2019, 2024),
             y = c(0.30, 0.30, 0.30),
             label = c("Operation Impact (2003–2015)",
                       "No zone-style program",
                       "Violence Reduction\nZones (2023–)"))
)
era_text$outcome_label <- factor(era_text$outcome_label,
  levels = c("Shootings", "Outdoor murder, robbery and felony assault"))

p1 <- ggplot(fig1, aes(target_year, pct_chg, color = series, group = series)) +
  geom_rect(data = eras, inherit.aes = FALSE,
            aes(xmin = xmin, xmax = xmax, ymin = -Inf, ymax = Inf, fill = fill),
            alpha = 0.55) +
  scale_fill_identity() +
  geom_hline(yintercept = 0, color = "#888888", linewidth = 0.4) +
  geom_line(linewidth = 0.9) +
  geom_point(size = 1.9) +
  geom_text(data = era_text, inherit.aes = FALSE,
            aes(x = x, y = y, label = label),
            size = 2.7, color = "#7A7A7A", vjust = 1, lineheight = 0.9) +
  scale_color_manual(values = c(
    "Top blocks selected on the prior year's count" = VC_RED,
    "All of New York City"                          = VC_BLUE
  )) +
  scale_y_continuous(labels = percent_format(accuracy = 1),
                     breaks = seq(-1, 1.5, 0.25),
                     expand = expansion(mult = c(0.05, 0.30))) +
  scale_x_continuous(breaks = seq(2010, 2025, 3),
                     expand = expansion(add = c(0.4, 0.4))) +
  facet_wrap(~ outcome_label, ncol = 1, scales = "free_y") +
  labs(
    title    = "In every summer from 2010 to 2025, the blocks that spiked the\nprevious year fell — far more than the city as a whole.",
    subtitle = paste("Year-over-year change in summer (June 1–Sept 30) incidents.",
                     "Each year, the simulated 'zones' are the\ntop NYC census blocks",
                     "by the prior year's count, covering roughly 12 sq mi —",
                     "the steady-state\nfootprint of NYPD's Violence Reduction Zones."),
    y = "Change vs. prior summer",
    caption = VC_SOURCE
  ) +
  theme_vc()

ggsave(file.path(FIG_DIR, "fig1_hero.png"),
       p1, width = 10.5, height = 7.5, dpi = 300, bg = "white")

fig1_csv <- fig1[, .(year = target_year,
                     outcome = outcome_label,
                     series, pct_change = round(pct_chg, 4))]
setorder(fig1_csv, outcome, series, year)
fwrite(fig1_csv, file.path(CSV_DIR, "fig1_year_series.csv"))

# =============================================================================
# FIGURE 2 — Summer 2020 acid test
# =============================================================================
fig2 <- results[target_year == 2020,
                .(outcome, spec, zone_pct_chg, city_pct_chg)] |>
  melt(id.vars = c("outcome", "spec"),
       measure.vars = c("zone_pct_chg", "city_pct_chg"),
       variable.name = "series", value.name = "pct_chg")

fig2[, series := fcase(
  series == "zone_pct_chg", "Selected blocks (top blocks from the prior period)",
  series == "city_pct_chg", "All of New York City"
)]
fig2[, series := factor(series,
  levels = c("Selected blocks (top blocks from the prior period)",
             "All of New York City"))]
fig2[, spec_label := fcase(
  spec == "three_year",   "Selected on prior 3 years",
  spec == "one_year",     "Selected on prior year",
  spec == "prior_summer", "Selected on prior summer"
)]
fig2[, spec_label := factor(spec_label,
  levels = c("Selected on prior 3 years",
             "Selected on prior year",
             "Selected on prior summer"))]
fig2[, outcome_label := fcase(
  outcome == "shootings",      "Shootings",
  outcome == "violent_street", "Outdoor murder, robbery and felony assault"
)]
fig2[, outcome_label := factor(outcome_label,
  levels = c("Shootings", "Outdoor murder, robbery and felony assault"))]

p2 <- ggplot(fig2, aes(spec_label, pct_chg, fill = series)) +
  geom_hline(yintercept = 0, color = "#888888", linewidth = 0.4) +
  geom_col(position = position_dodge(width = 0.78), width = 0.68) +
  geom_text(aes(label = scales::percent(pct_chg, accuracy = 1)),
            position = position_dodge(width = 0.78),
            vjust = ifelse(fig2$pct_chg >= 0, -0.5, 1.25),
            size = 3.2, color = "#333333") +
  scale_fill_manual(values = c(
    "Selected blocks (top blocks from the prior period)" = VC_RED,
    "All of New York City"                                = VC_BLUE
  )) +
  scale_y_continuous(labels = percent_format(accuracy = 1),
                     expand = expansion(mult = c(0.18, 0.22))) +
  facet_wrap(~ outcome_label, ncol = 1, scales = "free_y") +
  labs(
    title    = "Even in the summer of 2020, when New York's shootings increased 150%,\nthe blocks selected on 2019 still fell.",
    subtitle = paste("Percent change in summer 2020 vs summer 2019, in selected blocks and citywide.",
                     "\nThe selection effect held even as the city around the selected blocks surged."),
    y = "Change, summer 2020 vs summer 2019",
    caption = VC_SOURCE
  ) +
  theme_vc() +
  theme(legend.position = "top")

ggsave(file.path(FIG_DIR, "fig2_2020.png"),
       p2, width = 10.5, height = 7.5, dpi = 300, bg = "white")

fig2_csv <- fig2[, .(outcome = outcome_label,
                     selection_rule = spec_label,
                     series,
                     pct_change_2020_vs_2019 = round(pct_chg, 4))]
setorder(fig2_csv, outcome, selection_rule, series)
fwrite(fig2_csv, file.path(CSV_DIR, "fig2_2020.csv"))

# =============================================================================
# FIGURE 3 — NYPD's 2025 claimed gaps vs simulated mechanical gaps
#   "Pre-strategy" simulation means use target_year <= 2022.
# =============================================================================
# Restrict to 2010-2022 so the simulated gaps describe what selection alone
# produces BEFORE any Violence Reduction Zones existed. The simulated gap is
# therefore an apples-to-apples upper bound on the mechanical component of
# NYPD's reported 2025 zone-vs-city drops.
sim_pre <- results[target_year <= 2022,
                   .(zone_chg = mean(zone_pct_chg),
                     city_chg = mean(city_pct_chg),
                     gap = mean(rtm_gap_pct)),
                   by = .(outcome, spec)]

# NYPD's published 2025 zone-vs-citywide pairs (most-cited matched claims):
#   Shootings:       1st-9-mo-2025 zone shootings -47% vs full-year-2025 -24%.
#                    PR015 (Oct 2025) and PR001 (Jan 2026).
#   Major crime:     summer-plan-launch zone major crime -28% vs full-year -3%.
#                    PR010 (Jun 2025) and PR001 (Jan 2026).
nypd_claims <- data.table(
  outcome   = c("shootings", "violent_street"),
  zone_chg  = c(-0.47, -0.28),
  city_chg  = c(-0.24, -0.03),
  gap       = c(-0.47 - (-0.24), -0.28 - (-0.03))
)

fig3 <- rbind(
  nypd_claims[, .(outcome, source = "NYPD's 2025 claim (zone vs. citywide)",
                  zone_chg, city_chg, gap, ord = 1)],
  sim_pre[spec == "three_year",
          .(outcome, source = "Simulation: top blocks by prior 3 years",
            zone_chg, city_chg, gap, ord = 2)],
  sim_pre[spec == "one_year",
          .(outcome, source = "Simulation: top blocks by prior year",
            zone_chg, city_chg, gap, ord = 3)],
  sim_pre[spec == "prior_summer",
          .(outcome, source = "Simulation: top blocks by prior summer",
            zone_chg, city_chg, gap, ord = 4)]
)
fig3[, source := factor(source, levels = unique(source))]
fig3[, outcome_label := fcase(
  outcome == "shootings",      "Shootings",
  outcome == "violent_street", "Outdoor murder, robbery and felony assault\n(comparable to NYPD's 'major crime')"
)]
fig3[, outcome_label := factor(outcome_label, levels = c(
  "Shootings",
  "Outdoor murder, robbery and felony assault\n(comparable to NYPD's 'major crime')"
))]
fig3[, bar_fill := fifelse(grepl("NYPD", source), VC_GOLD, VC_RED)]
fig3[, source_ordered := reorder(source, -ord)]

p3 <- ggplot(fig3, aes(source_ordered, gap, fill = bar_fill)) +
  geom_hline(yintercept = 0, color = "#888888", linewidth = 0.4) +
  geom_col(width = 0.68) +
  geom_text(aes(label = sprintf("%+.0f pp", gap * 100)),
            hjust = -0.15, size = 3.4, color = "#1A1A1A", fontface = "bold") +
  scale_fill_identity() +
  scale_y_continuous(labels = function(x) sprintf("%+.0f pp", x * 100),
                     expand = expansion(mult = c(0.05, 0.05))) +
  coord_flip() +
  facet_wrap(~ outcome_label, ncol = 1, scales = "free_x") +
  labs(
    x = NULL,
    title    = "Drops attributed to NYPD's zone deployment fall within the range\nproduced by selection alone, in years before any zone strategy existed.",
    subtitle = paste("Gap between in-zone and citywide change, in percentage points",
                     "(more negative = zones fell more than city).",
                     "\nSimulated rows: average of summer-Y vs. summer-(Y−1), 2010–2022,",
                     "before the Violence Reduction Zones launched."),
    y = "Zone change minus citywide change (percentage points)",
    caption = paste0(VC_SOURCE,
                     "\nNYPD claims: end-of-year and first-9-months 2025 NYPD press releases.")
  ) +
  theme_vc() +
  theme(axis.text.y = element_text(size = 9.5, color = "#1A1A1A"),
        axis.title.y = element_blank())

ggsave(file.path(FIG_DIR, "fig3_claims_vs_sim.png"),
       p3, width = 11, height = 7.5, dpi = 300, bg = "white")

fig3_csv <- fig3[, .(outcome = fcase(
                       outcome == "shootings",      "Shootings",
                       outcome == "violent_street", "Outdoor murder, robbery and felony assault"
                     ),
                     source,
                     zone_pct_change = round(zone_chg, 4),
                     citywide_pct_change = round(city_chg, 4),
                     gap_percentage_points = round(gap * 100, 1))]
setorder(fig3_csv, outcome, -gap_percentage_points)
fwrite(fig3_csv, file.path(CSV_DIR, "fig3_claims_vs_sim.csv"))

# =============================================================================
# Bonus: full simulation export + data dictionary (designer reference)
# =============================================================================
file.copy(file.path(CSV_DIR, "results_long.csv"),
          file.path(CSV_DIR, "simulation_full.csv"),
          overwrite = TRUE)

dict <- data.table(
  field = c(
    "outcome", "spec", "target_year",
    "lookback_start", "lookback_end",
    "n_zone_blocks", "zone_area_sq_mi",
    "lookback_zone_count", "lookback_total_count", "zone_lookback_share",
    "zone_baseline", "zone_target",
    "city_baseline", "city_target",
    "zone_pct_chg", "city_pct_chg", "rtm_gap_pct",
    "zone_share_baseline", "zone_share_target"
  ),
  description = c(
    "Outcome: 'shootings' or 'violent_street' (outdoor murder, robbery, felony assault).",
    "Lookback window used to pick top blocks: 'three_year', 'one_year', or 'prior_summer'.",
    "Target summer year (Y). Comparison summer is Y-1.",
    "Start date of the lookback window used to score and rank blocks.",
    "End date of the lookback window used to score and rank blocks.",
    "Number of NYC census blocks in the simulated 'zone' (selected blocks).",
    "Total area of the selected blocks in square miles (target ~12).",
    "Total incident count in the lookback window across all selected blocks.",
    "Total incident count in the lookback window across all NYC.",
    "Selected blocks' share of citywide incidents during the lookback.",
    "Incidents in the selected blocks during the prior summer (Y-1, Jun 1 - Sep 30).",
    "Incidents in the selected blocks during the target summer (Y, Jun 1 - Sep 30).",
    "Incidents citywide during the prior summer.",
    "Incidents citywide during the target summer.",
    "Selected-block percent change: (zone_target - zone_baseline) / zone_baseline.",
    "Citywide percent change: (city_target - city_baseline) / city_baseline.",
    "Gap: zone_pct_chg - city_pct_chg (negative = zones fell more than city).",
    "Selected blocks' share of citywide incidents during the prior summer.",
    "Selected blocks' share of citywide incidents during the target summer."
  )
)
fwrite(dict, file.path(CSV_DIR, "simulation_full_dictionary.csv"))

message("Figures and CSVs written to:")
message("  ", FIG_DIR)
message("  ", CSV_DIR)
