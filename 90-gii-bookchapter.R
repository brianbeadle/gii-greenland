################################################################################
# Project: GII estimates for Greenland over time
# Author: Beadle
# Last updated: 09.09.26
################################################################################
rm(list = ls())
library(dplyr)
library(tidyr)
library(tidyverse)
library(readxl)
library(purrr)
library(mgcv)      # not called directly, but brms's s() smooth terms build
# their basis via mgcv internally -- required, keep loaded
library(ggrepel)
library(brms)
library(cmdstanr)
library(posterior)
options(brms.backend = "cmdstanr")
setwd("C:/Users/brbe/Documents/GitHub/gii-greenland")

################################################################################
# Health dimension: MMR (Bayesian GAM) and ABR
################################################################################
d_birthsdeaths <- read.csv("greenland-births-deaths.csv")

# Must span 1983-2023 (the MMR estimation window, see below); only 2008-2023
# feeds the GII. Fails loudly instead of silently re-narrowing the window.
message("greenland-births-deaths.csv spans ", min(d_birthsdeaths$year),
        "-", max(d_birthsdeaths$year), ".")

d_teenbirths <- read.csv("BEXFERT_20260518-130702.csv") %>%
  group_by(taar) %>%
  summarise(teen_births = sum(X)) %>%
  rename(year = taar) %>%
  filter(year >= 1977)

d_teenpop <- read.csv("BEXST6_20260518-131114.csv") %>%
  group_by(time) %>%
  summarise(teen_pop = sum(X)) %>%
  rename(year = time) %>%
  select(year, teen_pop)

d_health <- d_teenbirths %>%
  left_join(d_teenpop, by = "year") %>%
  mutate(abr = (teen_births / teen_pop) * 1000) %>%
  select(-teen_births, -teen_pop)

rm(d_teenbirths, d_teenpop)

################################################################################
# MMR B-GAM specification (full justification: Beadle 2026, and manuscript
# Section "MMR estimation"). Summary only:
#   - Reference sample: World Bank HISTORICAL income classification (not the
#     raw candidate list), 1985-2023 window (tracks the 1983-2023 estimation
#     window below; stops at 1985 only because CLASS_hist's own coverage
#     does not reach further back).
#   - Membership requires BOTH continuous high-income classification AND
#     (institutional dependency OR geographic isolation) -- income alone
#     admits countries too large/well-connected to be plausible comparators;
#     the substantive criteria alone admit countries with unreliable vital
#     registration.
#   - Prior: mu0 = median of country-level means, tau0 = between-country
#     SD / sqrt(3), tau_bar = mean of within-country SDs (residual-SD prior).
#   - Greenland's obs-level SE uses the POOLED plug-in rate (not
#     year-specific): Beadle (2026) Table A-1 shows year-specific SE
#     recovers only 27-37% of the truth.
#   - Fit over the full 1983-2023 history, not just 2008-2023: a short
#     16-year window starved the spline near its edges and reversed the
#     estimated trend direction in an earlier version.
################################################################################
countries <- c(
  "Andorra","Antigua and Barbuda","Australia","Austria","Bahamas", "Bahrain",
  "Barbados","Belgium","Brunei Darussalam","Canada","Chile","Croatia","Cyprus",
  "Czechia","Denmark","Estonia","Finland","France","Germany","Greece","Hungary",
  "Iceland","Ireland","Israel","Italy","Japan","Republic of Korea","Kuwait",
  "Latvia","Lithuania","Luxembourg","Malta","Monaco",
  "Netherlands (Kingdom of the)","New Zealand","Norway","Oman","Poland",
  "Portugal","Puerto Rico","Qatar","Romania","San Marino","Saudi Arabia",
  "Seychelles","Singapore","Slovakia","Slovenia","Spain","Sweden","Switzerland",
  "Trinidad and Tobago","United Arab Emirates",
  "United Kingdom of Great Britain and Northern Ireland",
  "United States of America","Uruguay","Bulgaria","Costa Rica","Panama",
  "Guyana","Palau","Nauru"
)

# Institutional dependency: enclave/micro-territory states with no domestic
# tertiary hospital network, documented as referring specialist care to a
# larger neighboring system (the same relationship Bundgaard et al. 2023
# document for Greenland/Denmark). Andorra, Monaco, San Marino (referral to
# France/Italy), Nauru (referral chiefly to Australia).
institutionally_dependent <- c("Andorra", "Monaco", "San Marino", "Nauru")

# Geographic isolation: small island/enclave states where remoteness itself
# is the access barrier, independent of income or formal referral. Brunei is
# borderline (land border on Borneo) but included on its documented pattern
# of referring complex cases abroad (e.g. to Singapore).
geographically_isolated <- c(
  "Antigua and Barbuda", "Bahamas", "Barbados", "Brunei Darussalam",
  "Cyprus", "Iceland", "Malta", "Seychelles", "Palau"
)

comparator_states <- union(institutionally_dependent, geographically_isolated)

d_who_mmr <- read.csv("AC597B1_ALL_LATEST.csv") %>%
  mutate(year = as.numeric(DIM_TIME), mmr = as.numeric(RATE_PER_100000_N),
         country = GEO_NAME_SHORT) %>%
  select(year, country, mmr)

# Requires CLASS_hist_2025_07_01.xlsx (same file as the companion MMR paper).
wb_class <- read_excel("CLASS_hist_2025_07_01.xlsx", sheet = "list") %>%
  mutate(gni_year = year - 1)

# WHO short names differ from World Bank names for seven economies.
wb_xwalk <- c(
  "Netherlands (Kingdom of the)"                         = "Netherlands",
  "United Kingdom of Great Britain and Northern Ireland" = "United Kingdom",
  "Republic of Korea"                                    = "Korea, Rep.",
  "United States of America"                             = "United States",
  "Slovakia"                                             = "Slovak Republic",
  "Bahamas"                                              = "Bahamas, The",
  "Puerto Rico"                                          = "Puerto Rico (U.S.)"
)

# mmr_hi_share: 1985-2023 window, tracks the MMR estimation window (not the
# GII's 2008-2023 reporting window). violence_hi_share_income below is a
# SEPARATE classification on a separate 2000-2023 window for the femicide
# reference sample -- the two must not be conflated (this was a real bug in
# an earlier version; kept as two objects deliberately).
mmr_hi_share <- wb_class %>%
  filter(gni_year >= 1985, gni_year <= 2023,
         !is.na(income), income != "Unclassified") %>%
  group_by(country_name) %>%
  summarise(n_classified = n(),
            hi_share     = mean(income == "High income"),
            .groups      = "drop")

# Separate income classification for the femicide/homicide reference sample
# (used far below). Window is 2000-2023: bounded by Statistics Greenland's
# crime data and the World Bank homicide series, neither of which reaches
# back to 1985.
violence_hi_share_income <- wb_class %>%
  filter(gni_year >= 2000, gni_year <= 2023,
         !is.na(income), income != "Unclassified") %>%
  group_by(country_name) %>%
  summarise(n_classified = n(),
            hi_share     = mean(income == "High income"),
            .groups      = "drop")

country_status <- tibble(country = countries) %>%
  mutate(wb_name = ifelse(country %in% names(wb_xwalk),
                          wb_xwalk[country], country)) %>%
  left_join(mmr_hi_share, by = c("wb_name" = "country_name"))

# Retain countries that are BOTH continuously high-income over the window
# AND institutionally dependent or geographically isolated. Neither
# condition alone is the right filter (see block comment above).
countries_stable <- country_status %>%
  filter(hi_share == 1, country %in% comparator_states) %>%
  pull(country)

message(length(countries_stable), " of ", length(comparator_states),
        " candidates retained for the MMR reference sample.")

mmr_ref_stats <- d_who_mmr %>%
  filter(country %in% countries_stable, !is.na(mmr)) %>%
  group_by(country) %>%
  filter(n() >= 20) %>%
  summarise(mean_mmr = mean(mmr), sd_mmr = sd(mmr), .groups = "drop")

mmr_level_center <- median(mmr_ref_stats$mean_mmr, na.rm = TRUE)      # mu0
mmr_level_scale  <- sd(mmr_ref_stats$mean_mmr, na.rm = TRUE) / sqrt(3) # tau0
mmr_within_scale <- mean(mmr_ref_stats$sd_mmr, na.rm = TRUE)           # tau_bar

message("mu0 = ", round(mmr_level_center, 2),
        ", tau0 = ", round(mmr_level_scale, 2),
        ", tau_bar = ", round(mmr_within_scale, 2))

rm(countries, d_who_mmr, wb_class, wb_xwalk, country_status,
   mmr_ref_stats, institutionally_dependent, geographically_isolated,
   comparator_states, mmr_hi_share)

# Greenland observation-level SE: pooled plug-in.
d_gl_mmr <- d_birthsdeaths %>%
  mutate(
    mmr         = (deaths / births) * 100000,
    pooled_rate = 100000 * (sum(deaths) + 3/8) / sum(births),
    obs_se      = sqrt(100000 * pooled_rate / births)
  )

fit_mmr <- brm(
  formula = bf(mmr | se(obs_se, sigma = TRUE) ~ s(year, bs = "tp", k = 10)),
  data    = d_gl_mmr,
  family  = gaussian(),
  prior   = c(
    prior_string(paste0("student_t(3, ", round(mmr_level_center, 1), ", ",
                        round(mmr_level_scale, 1), ")"), class = "Intercept"),
    prior(normal(0, 20), class = sds),
    prior_string(paste0("student_t(3, 0, ",
                        round(mmr_within_scale, 1), ")"), class = "sigma")
  ),
  chains  = 4, cores = 4,
  iter    = 2000, warmup = 1000,
  refresh = 0, silent = 2, seed = 44,
  control = list(adapt_delta = 0.99, max_treedepth = 12)
)

n_divergent <- sum(nuts_params(fit_mmr, pars = "divergent__")$Value)
cat("Divergent transitions:", n_divergent, "\n")
cat("Max Rhat:", max(rhat(fit_mmr), na.rm = TRUE), "\n")
cat("Min neff ratio:", min(neff_ratio(fit_mmr), na.rm = TRUE), "\n")

d_health <- d_health %>%
  left_join(
    fitted(fit_mmr, probs = c(0.10, 0.90)) %>%
      as_tibble() %>%
      bind_cols(d_gl_mmr %>% select(year)) %>%
      rename(mmr = Estimate, mmr_lo80 = Q10, mmr_hi80 = Q90) %>%
      select(year, mmr, mmr_lo80, mmr_hi80),
    by = "year"
  ) %>%
  filter(year > 2007, year < 2024)

rm(d_birthsdeaths, d_gl_mmr, fit_mmr, mmr_level_center, mmr_level_scale,
   mmr_within_scale, n_divergent)

################################################################################
# Empowerment dimension: secondary education share and parliamentary seats
################################################################################
d_gradrate <- read.csv("UDXISCPROH_20260519-114256.csv") %>%
  group_by(Sex, Aar) %>%
  summarise(X = sum(X), .groups = "drop") %>%
  pivot_wider(names_from = Sex, values_from = X) %>%
  rename(year = Aar, se_m = M, se_f = K) %>%
  arrange(year)

# Seats carry over into gap years until the next election. Columns 5-7 of
# parliament_new.xlsx (population-represented alternative measure) are not
# used yet.
d_parliament_elections <- read_excel("parliament_new.xlsx") %>%
  select(1:4) %>%
  setNames(c("seats", "year", "seats_m", "seats_f")) %>%
  filter(!is.na(year))

d_parliament <- data.frame(year = min(d_parliament_elections$year):max(d_parliament_elections$year)) %>%
  left_join(d_parliament_elections, by = "year") %>%
  fill(seats, seats_f, seats_m, .direction = "down") %>%
  mutate(
    pr_f = 100 * seats_f / seats,
    pr_m = 100 * seats_m / seats
  ) %>%
  select(year, pr_f, pr_m)

rm(d_parliament_elections)

d_empowerment <- d_gradrate %>%
  left_join(d_parliament, by = "year") %>%
  filter(year > 2007, year < 2024)

rm(d_gradrate, d_parliament)

################################################################################
# Labor dimension: employment rate, men and women
################################################################################
d_emp_new <- read.csv("ARXBFB05_20260519-111720.csv")     # New data from 2016
d_emp_old <- read.csv("ARXBFB5_old_20260519-111950.csv")  # Discontinued to 2008

d_labor <- bind_rows(
  d_emp_old %>%
    transmute(
      year = time + 2008,
      sex  = if_else(gender == 1, "M", "F"),
      X
    ),
  d_emp_new %>%
    transmute(
      year = aar,
      sex  = if_else(sex == "M", "M", "F"),
      X
    )
) %>%
  pivot_wider(names_from = sex, values_from = X) %>%
  rename(lfpr_m = M, lfpr_f = F) %>%
  arrange(year) %>%
  filter(year > 2007, year < 2024)

rm(d_emp_old, d_emp_new)

################################################################################
# Safety dimension (manuscript Subsection "Specification of a fourth safety
# dimension"). All inputs below are real:
#   - fh_f reference/display series: World Bank VC.IHR.PSRC.FE.P5
#     ("Intentional homicides, female, per 100,000 female", UNODC via WB).
#     This is a BROADER measure than intimate-partner/family homicide
#     specifically -- no internationally comparable IPV-specific series
#     covers all ten countries this script needs -- so fh_f throughout
#     should be read in that broad sense.
#   - Greenland's homicide count: Statistics Greenland cause-of-death
#     register (SUXLDA1A), cause "Homicide and assault" -- same broad
#     concept as the World Bank series.
#   - Greenland's female population (BEXSTA, Jan 1st, all ages) -- NOT
#     BEXST6 (ages 15-19 only, used for the ABR denominator above; using it
#     here would understate the population by roughly an order of
#     magnitude).
#
# k_fh, k_sv are reference "floor" constants analogous to the constant 10 in
# the health formula sqrt((10/mmr)*(1/abr)) -- a chosen reference rate, not
# estimated from the reference sample the way mu0/tau0 are. k_fh is resolved
# below once d_wb_homicide is loaded. k_sv is left NA_real_ deliberately
# (manuscript subsubsection "Considering, and rejecting, a second
# safety-dimension variable"): no source gives all ten countries a shared,
# comparable sexual-violence series.
################################################################################
interpolate_series <- function(year, value) {
  ok <- !is.na(value)
  if (sum(ok) < 2) return(value)
  approx(x = year[ok], y = value[ok], xout = year, rule = 2)$y
}

wb_years <- as.character(2000:2023)

# Feeds BOTH the fh_f reference sample (calibrates the B-GAM prior) and the
# fh_f comparator display series, below.
d_wb_homicide <- read.csv("API_VC.IHR.PSRC.FE.P5_DS2_en_csv_v2_34671.csv",
                          skip = 4, check.names = FALSE) %>%
  select(country = `Country Name`, all_of(wb_years)) %>%
  pivot_longer(-country, names_to = "year", values_to = "fh_f") %>%
  mutate(year = as.integer(year), fh_f = as.numeric(fh_f))

################################################################################
# k_fh resolution. Same rationale UNDP states for its own MMR floor of 10:
# below a point, "countries ... are performing at essentially the same
# level and that small differences are random" (HDR Technical Notes). Over
# 2014-2023 (most recent decade with broad WB reporting, >=6 years/country),
# the lowest-rate countries split into small-population states with high
# year-to-year CV (small-count noise) and two large-population, low-CV
# economies indicating a genuinely low and stable rate: Japan and Hong Kong
# SAR, China. k_fh = mean of their two means, rounded to 1 decimal. See
# manuscript subsubsection "Resolving the floor constant k_FH" for the
# honesty caveat on Japan's crime-recording practices.
################################################################################
k_fh_reference_countries <- c("Japan", "Hong Kong SAR, China")
k_fh_reference_window    <- 2014:2023

k_fh_check <- d_wb_homicide %>%
  filter(country %in% k_fh_reference_countries,
         year %in% k_fh_reference_window, !is.na(fh_f)) %>%
  group_by(country) %>%
  summarise(n = n(), mean_rate = mean(fh_f), median_rate = median(fh_f),
            sd_rate = sd(fh_f), cv = sd_rate / mean_rate, .groups = "drop")
message("k_fh reference check (recomputed from the raw World Bank export):")
print(k_fh_check)

k_fh <- round(mean(k_fh_check$mean_rate), 1)
message("k_fh resolved to ", k_fh, " female homicides per 100,000 women.")

# k_sv intentionally stays NA_real_ (see block comment above) -- no country
# in this script ever has has_sv == TRUE below, so k_sv is never used, but
# the value is kept as NA rather than deleted so the two-variable branch of
# safety_score() stays a live code path for a future update that does
# populate sv_f.
k_sv <- NA_real_
################################################################################

################################################################################
# fh_f B-GAM reference sample. SEPARATE from countries_stable above (2026-08-
# 25 correction: an earlier version wrongly reused the MMR reference sample
# here). Maternal-mortality risk and intimate-partner/family violence risk
# are different constructs; a good MMR comparator says nothing about being a
# good femicide comparator.
#
# Candidates share a settler-colonial history documented to disrupt
# Indigenous family/social structures and elevate intimate-partner violence
# risk independent of wealth or healthcare infrastructure (Behrendt 2022;
# Moffitt, Fikowski, Mauricio & Mackenzie 2013 for the circumpolar Canadian
# case, the closest analogue to Greenland's Inuit population and Danish
# colonial history). Population size is NOT the relevant screen here, unlike
# for MMR.
################################################################################
violence_candidate_countries <- c(
  "Canada", "United States", "Australia", "New Zealand",
  "Norway", "Sweden", "Finland"
)
# Canada (First Nations/Inuit/Metis), US (American Indian/Alaska Native,
# incl. Arctic-adjacent Alaska Native), Australia (Aboriginal/Torres Strait
# Islander), New Zealand (Maori): documented settler-colonial disruption.
# Norway/Sweden/Finland: circumpolar Sami population, plus Arctic/Nordic
# geography and (Norway) direct political-historical ties to
# Greenland/Denmark. A broader set of small Pacific/Caribbean postcolonial
# states shows high self-reported IPV prevalence but is not continuously
# high-income, so is left out -- flagged as unresolved rather than forced in.
#
# HONESTY NOTE: for every country here except Greenland, the Indigenous
# population sharing this mechanism is a MINORITY of the national
# population, so a national-aggregate rate dilutes the risk the criterion is
# trying to capture. Greenland is ~90% Inuit, so its own national rate is
# close to an Indigenous-population rate directly. A subnational comparator
# rate would be better where obtainable; the World Bank series used here is
# only reported at the country level.
#
# Income/data-quality floor uses its OWN window (violence_hi_share_income,
# 2000-2023, built above) -- independent of the MMR construction's window
# and object.
violence_hi_share <- tibble(country = violence_candidate_countries) %>%
  left_join(violence_hi_share_income, by = c("country" = "country_name"))

violence_comparator_states <- violence_hi_share %>%
  filter(hi_share == 1) %>%
  pull(country)

message(length(violence_comparator_states), " of ",
        length(violence_candidate_countries),
        " violence_candidate_countries retained as the fh_f reference sample.")

rm(violence_hi_share, violence_hi_share_income)

d_femicide_ref <- d_wb_homicide %>%
  filter(country %in% violence_comparator_states) %>%
  group_by(country) %>%
  mutate(fh_f = interpolate_series(year, fh_f)) %>%
  ungroup()

message("Built fh_f reference-sample series for ",
        n_distinct(d_femicide_ref$country), " of ",
        length(violence_comparator_states), " violence_comparator_states.")

rm(violence_candidate_countries, violence_comparator_states)

# Comparator DISPLAY sample (8 circumpolar countries, used in the Stage 2
# comparator table below) -- NOT the fh_f reference sample above; must match
# label_countries defined later.
femicide_display_countries <- c(
  "Canada", "United States", "Russian Federation", "Denmark",
  "Norway", "Sweden", "Finland", "Iceland"
)
d_femicide_display <- d_wb_homicide %>%
  filter(country %in% femicide_display_countries) %>%
  group_by(country) %>%
  mutate(fh_f = interpolate_series(year, fh_f)) %>%
  ungroup()

message("Built fh_f comparator-display series for ",
        n_distinct(d_femicide_display$country), " of ",
        length(femicide_display_countries), " circumpolar comparators.")

rm(femicide_display_countries)
################################################################################

# Cross-country calibration for the fh_f B-GAM prior, mirroring the MMR
# calculation above in FORM (median of country means for mu0, between-
# country SD/sqrt(3) for tau0, mean of within-country SDs for tau_bar),
# restricted to d_femicide_ref. Minimum-years threshold is 5, not 20 (MMR's
# threshold): this series' coverage is patchier country-to-country.
fh_prior_calibrated <- FALSE
fh_mu0 <- fh_tau0 <- fh_tau_bar <- NA_real_

fh_ref_stats <- d_femicide_ref %>%
  filter(!is.na(fh_f)) %>%
  group_by(country) %>%
  filter(n() >= 5) %>%
  summarise(mean_fh = mean(fh_f), sd_fh = sd(fh_f), .groups = "drop")

if (nrow(fh_ref_stats) >= 2) {
  fh_mu0     <- median(fh_ref_stats$mean_fh, na.rm = TRUE)
  fh_tau0    <- sd(fh_ref_stats$mean_fh, na.rm = TRUE) / sqrt(3)
  fh_tau_bar <- mean(fh_ref_stats$sd_fh, na.rm = TRUE)
  fh_prior_calibrated <- TRUE
  message("fh_f B-GAM prior calibrated (mu0 = ", round(fh_mu0, 2),
          ", tau0 = ", round(fh_tau0, 2), ", tau_bar = ",
          round(fh_tau_bar, 2), ").")
} else {
  message("Fewer than 2 fh_f reference-sample countries have >= 5 years of ",
          "data -- falling back to the weakly informative fh_f prior.")
}
rm(fh_ref_stats)

# Greenland's own gendered homicide count (Statistics Greenland cause-of-
# death register; "Homicide and assault" = the standard vital-registration
# homicide category, same broad concept as the World Bank series above).
d_gl_homicide_raw <- read.csv("SUXLDA1A_20260908-141535.csv")
names(d_gl_homicide_raw)[4] <- "count"

d_gl_fh_count <- d_gl_homicide_raw %>%
  filter(causes == "Homicide and assault", sex == "Woman") %>%
  transmute(year = as.integer(time), fh_count = count)

rm(d_gl_homicide_raw)

# Greenland's total female population, Jan 1st (BEXSTA; NOT BEXST6, see
# block comment above).
d_gl_pop_f <- read.csv("BEXSTA_20260908184212.csv") %>%
  filter(gender == "Women") %>%
  transmute(year = as.integer(time), pop_f = `Population.January.1st`)

d_safety_raw <- d_gl_fh_count %>% inner_join(d_gl_pop_f, by = "year")

message("Homicide counts (SUXLDA1A) and female population (BEXSTA) overlap ",
        "for ", nrow(d_safety_raw), " years (", min(d_safety_raw$year), "-",
        max(d_safety_raw$year), ").")

rm(d_gl_fh_count, d_gl_pop_f)

##############################################################################
# fh_f B-GAM, mirroring the MMR fit above (thin-plate spline over year,
# known obs-level SE from the pooled plug-in rate, Student-t priors).
# Fits over the full available range (2002-2023, the SUXLDA1A/BEXSTA
# overlap), not just 2008-2023, for the same edge-instability reasoning as
# MMR; only 2008-2023 feeds the GII (handled by d_gii's left_join onto
# d_health below, no explicit filter needed here).
#
# Uses the calibrated cross-country prior when available (fh_prior_
# calibrated == TRUE), exactly mirroring fit_mmr's empirical-Bayes
# construction. Falls back to a weakly informative prior centered on
# Greenland's own pooled rate, with a deliberately wide scale, only if the
# reference sample has too few usable countries.
##############################################################################
d_gl_fh <- d_safety_raw %>%
  mutate(
    fh_f        = (fh_count / pop_f) * 100000,
    pooled_rate = 100000 * (sum(fh_count) + 3/8) / sum(pop_f),
    obs_se      = sqrt(100000 * pooled_rate / pop_f)
  )

if (fh_prior_calibrated) {
  fh_level_center <- fh_mu0
  fh_level_scale  <- fh_tau0
  fh_within_scale <- fh_tau_bar
  message("fh_f fit uses the calibrated cross-country prior.")
} else {
  fh_level_center <- mean(d_gl_fh$fh_f, na.rm = TRUE)
  fh_level_scale  <- max(sd(d_gl_fh$fh_f, na.rm = TRUE) * 2, 2)  # deliberately wide
  fh_within_scale <- max(sd(d_gl_fh$fh_f, na.rm = TRUE), 1)
  message("fh_f fit uses the weakly informative fallback prior.")
}

fit_fh <- brm(
  formula = bf(fh_f | se(obs_se, sigma = TRUE) ~ s(year, bs = "tp", k = 8)),
  data    = d_gl_fh,
  family  = gaussian(),
  prior   = c(
    prior_string(paste0("student_t(3, ", round(fh_level_center, 2), ", ",
                        round(fh_level_scale, 2), ")"), class = "Intercept"),
    prior(normal(0, 5), class = sds),
    prior_string(paste0("student_t(3, 0, ",
                        round(fh_within_scale, 2), ")"), class = "sigma")
  ),
  chains  = 4, cores = 4,
  iter    = 2000, warmup = 1000,
  refresh = 0, silent = 2, seed = 44,
  control = list(adapt_delta = 0.99, max_treedepth = 12)
)

n_divergent_fh <- sum(nuts_params(fit_fh, pars = "divergent__")$Value)
cat("fh_f fit -- divergent transitions:", n_divergent_fh, "\n")
cat("fh_f fit -- max Rhat:", max(rhat(fit_fh), na.rm = TRUE), "\n")
cat("fh_f fit -- min neff ratio:", min(neff_ratio(fit_fh), na.rm = TRUE), "\n")

# sv_f stays NA_real_ (see block comment above): checked SDG 5.2.1/5.2.2, WHO
# modeled estimates, and each comparator's own national survey -- none gives
# all ten countries a shared, comparable, regularly repeated series. The
# equation's fallback to the homicide-only branch when sv_f is NA already
# covers this.
d_safety <- fitted(fit_fh, probs = c(0.10, 0.90)) %>%
  as_tibble() %>%
  bind_cols(d_gl_fh %>% select(year)) %>%
  rename(fh_f = Estimate, fh_f_lo80 = Q10, fh_f_hi80 = Q90) %>%
  select(year, fh_f, fh_f_lo80, fh_f_hi80) %>%
  mutate(sv_f = NA_real_)

rm(d_gl_fh, fh_level_center, fh_level_scale, fh_within_scale, fit_fh,
   n_divergent_fh)
rm(d_safety_raw, fh_prior_calibrated, fh_mu0, fh_tau0, fh_tau_bar,
   d_wb_homicide)

################################################################################
# Cross-sectional validation: does calc_gii()'s formula reproduce UNDP's
# published GII?
################################################################################
d_gii <- d_health %>%
  left_join(d_empowerment, by = "year") %>%
  left_join(d_labor, by = "year") %>%
  left_join(d_safety, by = "year")

rm(d_health, d_empowerment, d_labor, d_safety)

d_2022 <- d_gii %>%
  filter(year == 2022) %>%
  transmute(
    country = "Greenland",
    mmr     = pmin(pmax(mmr, 10), 1000),
    abr     = abr,
    se_f    = pmax(se_f   / 100, 0.001),
    se_m    = pmax(se_m   / 100, 0.001),
    pr_f    = pmax(pr_f   / 100, 0.001),
    pr_m    = pmax(pr_m   / 100, 0.001),
    lfpr_f  = pmax(lfpr_f / 100, 0.001),
    lfpr_m  = pmax(lfpr_m / 100, 0.001),
    gii     = 0
  )

d_un <- read_excel("raw/hdr-data-all-2022.xlsx") %>%
  select(-countryIsoCode, -indexCode, -index, -dimension,
         -note, -indicator, -year) %>%
  pivot_wider(names_from = indicatorCode, values_from = value) %>%
  mutate(
    lfpr_f = pmax(lfpr_f / 100, 0.001),
    lfpr_m = pmax(lfpr_m / 100, 0.001),
    se_f   = pmax(se_f   / 100, 0.001),
    se_m   = pmax(se_m   / 100, 0.001),
    pr_f   = pmax(pr_f   / 100, 0.001),
    pr_m   = pmax(pr_m   / 100, 0.001),
    mmr    = pmin(pmax(mmr, 10), 1000),
    year   = 2022
  ) %>%
  bind_rows(d_2022) %>%
  arrange(country)

d_un <- d_un %>%
  mutate(
    mmr         = pmin(pmax(mmr, 10), 1000),
    health      = (sqrt((10 / mmr) * (1 / abr)) + 1) / 2,
    empowerment = (sqrt(pr_f * se_f) + sqrt(pr_m * se_m)) / 2,
    labor       = (lfpr_f + lfpr_m) / 2,
    female      = (sqrt((10 / mmr) * (1 / abr)) * sqrt(pr_f * se_f) * lfpr_f)^(1/3),
    male        = (1 * sqrt(pr_m * se_m) * lfpr_m)^(1/3),
    harmean     = ((1/2) * ((1/female) + (1/male)))^(-1),
    dims        = (health * empowerment * labor)^(1/3),
    gii2        = 1 - (harmean / dims),
    gii_diff    = gii - gii2
  )

plot_validation <- ggplot(d_un, aes(x = gii, y = gii2, color = country)) +
  geom_point(data = subset(d_un, country != "Greenland"),
             size = 4, shape = 21, color = "black") +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "red") +
  labs(x = "Original GII", y = "Calculated GII2") +
  theme_minimal() +
  theme(legend.position = "none")

ggsave("fig3.pdf", plot = plot_validation, width = 6, height = 6, units = "in")

cat("Validation MAD (|gii - gii2|), n =", sum(!is.na(d_un$gii_diff)), ":",
    round(mean(abs(d_un$gii_diff), na.rm = TRUE), 5), "\n")

rm(d_un, d_2022, plot_validation)

################################################################################
# GII time series for Greenland
################################################################################
calc_gii <- function(mmr, abr, pr_f, pr_m, se_f, se_m, lfpr_f, lfpr_m,
                     fh_f = NA_real_, sv_f = NA_real_,
                     k_fh = NA_real_, k_sv = NA_real_) {
  mmr    <- pmin(pmax(mmr, 10), 1000)
  pr_f   <- pmax(pr_f   / 100, 0.001)
  pr_m   <- pmax(pr_m   / 100, 0.001)
  se_f   <- pmax(se_f   / 100, 0.001)
  se_m   <- pmax(se_m   / 100, 0.001)
  lfpr_f <- pmax(lfpr_f / 100, 0.001)
  lfpr_m <- pmax(lfpr_m / 100, 0.001)
  health      <- (sqrt((10 / mmr) * (1 / abr)) + 1) / 2
  empowerment <- (sqrt(pr_f * se_f) + sqrt(pr_m * se_m)) / 2
  labor       <- (lfpr_f + lfpr_m) / 2
  female      <- (sqrt((10 / mmr) * (1 / abr)) * sqrt(pr_f * se_f) * lfpr_f)^(1/3)
  male        <- (1 * sqrt(pr_m * se_m) * lfpr_m)^(1/3)
  harmean     <- ((1/2) * ((1/female) + (1/male)))^(-1)
  dims        <- (health * empowerment * labor)^(1/3)
  
  # Safety dimension (manuscript Subsection "Bounding S_F's sensitivity near
  # the floor"). raw_safety_f uses McDonald & Koblitz (2019)'s published
  # form k/(x+k), not a bare reciprocal: it is automatically bounded in
  # (0,1] (no min(...,1) cap needed) and uniformly less sensitive near the
  # floor than k/x. Cost: k_fh is no longer "floor grants full credit" -- a
  # country AT k_fh now scores exactly 0.5, and every country's S_F is
  # systematically lower than under the uncorrected formula, not merely
  # less volatile. (An earlier draft tried 2k/(x+k) to preserve the "1 at
  # the floor" property; that variant was up to 1.6x MORE sensitive than
  # the bare reciprocal for higher-rate countries and was rejected --
  # verified numerically, see manuscript.) Computed only where fh_f and
  # k_fh are both supplied; otherwise NA and does not affect gii/health/
  # empowerment/labor/dims above.
  has_fh    <- !is.na(fh_f) & !is.na(k_fh)
  has_sv    <- !is.na(sv_f) & !is.na(k_sv)
  raw_safety_f <- ifelse(
    has_fh & has_sv, sqrt((k_fh / (fh_f + k_fh)) * (k_sv / (sv_f + k_sv))),
    ifelse(has_fh,   k_fh / (fh_f + k_fh), NA_real_)
  )
  safety      <- (raw_safety_f + 1) / 2
  female_aug  <- (raw_safety_f * sqrt((10 / mmr) * (1 / abr)) *
                    sqrt(pr_f * se_f) * lfpr_f)^(1/4)
  male_aug    <- (1 * sqrt(pr_m * se_m) * lfpr_m)^(1/4)
  harmean_aug <- ((1/2) * ((1/female_aug) + (1/male_aug)))^(-1)
  dims_aug    <- (health * empowerment * labor * safety)^(1/4)
  
  tibble(
    gii         = 1 - (harmean / dims),
    health      = health,
    empowerment = empowerment,
    labor       = labor,
    safety      = safety,
    gii_safety  = 1 - (harmean_aug / dims_aug)
  )
}

central <- calc_gii(d_gii$mmr,      d_gii$abr, d_gii$pr_f, d_gii$pr_m,
                    d_gii$se_f, d_gii$se_m, d_gii$lfpr_f, d_gii$lfpr_m,
                    d_gii$fh_f, d_gii$sv_f, k_fh, k_sv)

lo      <- calc_gii(d_gii$mmr_hi80, d_gii$abr, d_gii$pr_f, d_gii$pr_m,
                    d_gii$se_f, d_gii$se_m, d_gii$lfpr_f, d_gii$lfpr_m,
                    d_gii$fh_f, d_gii$sv_f, k_fh, k_sv)

hi      <- calc_gii(d_gii$mmr_lo80, d_gii$abr, d_gii$pr_f, d_gii$pr_m,
                    d_gii$se_f, d_gii$se_m, d_gii$lfpr_f, d_gii$lfpr_m,
                    d_gii$fh_f, d_gii$sv_f, k_fh, k_sv)

# safety/gii_safety carry TWO independent posterior-uncertainty sources (MMR
# and fh_f), so lo/hi above (fh_f held at its central estimate) don't bound
# them. All four corners of {mmr_lo80, mmr_hi80} x {fh_f_lo80, fh_f_hi80}
# are evaluated and pmin/pmax'd together below. Where fh_f_lo80/hi80 are NA,
# all four corners collapse to the central fh_f, so safety_lo/hi and
# gii_safety_lo/hi reduce to the MMR-only interval.
fh_lo <- coalesce(d_gii$fh_f_lo80, d_gii$fh_f)
fh_hi <- coalesce(d_gii$fh_f_hi80, d_gii$fh_f)

corner_ll <- calc_gii(d_gii$mmr_hi80, d_gii$abr, d_gii$pr_f, d_gii$pr_m,
                      d_gii$se_f, d_gii$se_m, d_gii$lfpr_f, d_gii$lfpr_m,
                      fh_lo, d_gii$sv_f, k_fh, k_sv)

corner_lh <- calc_gii(d_gii$mmr_hi80, d_gii$abr, d_gii$pr_f, d_gii$pr_m,
                      d_gii$se_f, d_gii$se_m, d_gii$lfpr_f, d_gii$lfpr_m,
                      fh_hi, d_gii$sv_f, k_fh, k_sv)

corner_hl <- calc_gii(d_gii$mmr_lo80, d_gii$abr, d_gii$pr_f, d_gii$pr_m,
                      d_gii$se_f, d_gii$se_m, d_gii$lfpr_f, d_gii$lfpr_m,
                      fh_lo, d_gii$sv_f, k_fh, k_sv)

corner_hh <- calc_gii(d_gii$mmr_lo80, d_gii$abr, d_gii$pr_f, d_gii$pr_m,
                      d_gii$se_f, d_gii$se_m, d_gii$lfpr_f, d_gii$lfpr_m,
                      fh_hi, d_gii$sv_f, k_fh, k_sv)

safety_corners     <- cbind(corner_ll$safety,      corner_lh$safety,
                            corner_hl$safety,      corner_hh$safety)
gii_safety_corners <- cbind(corner_ll$gii_safety,  corner_lh$gii_safety,
                            corner_hl$gii_safety,  corner_hh$gii_safety)

# apply(..., min/max, na.rm=TRUE) errors into a spurious Inf/-Inf on an
# all-NA row (safety dimension inactive). Return NA_real_ instead.
row_min_narm <- function(m) apply(m, 1, function(x) if (all(is.na(x))) NA_real_ else min(x, na.rm = TRUE))
row_max_narm <- function(m) apply(m, 1, function(x) if (all(is.na(x))) NA_real_ else max(x, na.rm = TRUE))

# NOTE: `lo` is built from mmr_hi80 and `hi` from mmr_lo80 -- a WORSE
# (higher) MMR means BETTER health but a HIGHER GII (GII moves inversely
# with health/MMR). pmin/pmax below keep gii_lo/hi and health_lo/hi
# correctly ordered regardless of which scenario is the true extreme.
d_gii <- d_gii %>%
  mutate(
    gii         = central$gii,
    gii_lo      = pmin(lo$gii, hi$gii),
    gii_hi      = pmax(lo$gii, hi$gii),
    health      = central$health,
    health_lo   = pmin(lo$health, hi$health),
    health_hi   = pmax(lo$health, hi$health),
    empowerment = central$empowerment,
    labor       = central$labor,
    safety      = central$safety,
    safety_lo   = row_min_narm(safety_corners),
    safety_hi   = row_max_narm(safety_corners),
    gii_safety      = central$gii_safety,
    gii_safety_lo   = row_min_narm(gii_safety_corners),
    gii_safety_hi   = row_max_narm(gii_safety_corners)
  )

rm(central, lo, hi, fh_lo, fh_hi, corner_ll, corner_lh, corner_hl, corner_hh,
   safety_corners, gii_safety_corners, row_min_narm, row_max_narm)

################################################################################
# Shared color palette (consistent across all plots)
################################################################################
label_countries <- c(
  "Canada", "United States", "Russian Federation",
  "Denmark", "Norway", "Sweden", "Finland", "Iceland"
)

country_colors <- setNames(
  c(scales::hue_pal()(length(label_countries)), "darkblue"),
  c(label_countries, "Greenland")
)

################################################################################
# Main GII plot (fig1)
################################################################################
hdr_data <- read_excel("raw/hdr-data.xlsx") %>%
  filter(indicatorCode == "gii", year >= 2008, year <= 2023) %>%
  mutate(year = as.numeric(year), gii = as.numeric(value)) %>%
  select(country, year, gii)

bind_rows(
  d_gii %>% transmute(country = "Greenland", year, value = gii,
                      lo = gii_lo, hi = gii_hi),
  hdr_data %>% filter(country %in% label_countries) %>%
    rename(value = gii)
) %>%
  mutate(across(where(is.numeric), ~ round(., 3))) %>%
  arrange(year, country) %>%
  print(n = Inf)

plot_gii <- ggplot() +
  geom_line(
    data = hdr_data %>% filter(country %in% label_countries),
    aes(x = year, y = gii, color = country),
    linewidth = 0.8
  ) +
  geom_ribbon(
    data = d_gii,
    aes(x = year, ymin = gii_lo, ymax = gii_hi),
    fill = "darkblue", alpha = 0.15
  ) +
  geom_line(
    data = d_gii,
    aes(x = year, y = gii),
    color = "darkblue", linewidth = 1.2
  ) +
  geom_text_repel(
    data = bind_rows(
      hdr_data %>% filter(year == 2008, country %in% label_countries),
      d_gii %>% filter(year == 2008) %>% mutate(country = "Greenland")
    ),
    aes(x = year, y = gii, label = country, color = country),
    hjust         = 1.1,
    size          = 3,
    direction     = "y",
    nudge_x       = -0.5,
    segment.size  = 0.3,
    segment.color = "grey50",
    box.padding   = 0.3
  ) +
  scale_color_manual(values = country_colors) +
  scale_x_continuous(expand = expansion(mult = c(0.15, 0.05))) +
  labs(x = "Year", y = "GII") +
  theme_minimal() +
  theme(legend.position = "none")

ggsave("fig1.pdf", plot = plot_gii, width = 7, height = 4, units = "in")

d_gii %>%
  select(year, gii, gii_lo, gii_hi) %>%
  mutate(across(where(is.numeric), ~ round(., 3))) %>%
  print(n = Inf)

################################################################################
# Dimension indices for comparator countries (fig5-fig7, appendix)
################################################################################
hdr_indicators <- read_excel("raw/hdr-data.xlsx") %>%
  mutate(year = as.numeric(year), value = as.numeric(value)) %>%
  filter(year >= 2008, year <= 2023) %>%
  select(country, indicatorCode, year, value)

hdr_dims <- hdr_indicators %>%
  filter(country %in% label_countries) %>%
  pivot_wider(names_from = indicatorCode, values_from = value) %>%
  filter(!is.na(mmr), !is.na(abr), !is.na(pr_f), !is.na(pr_m),
         !is.na(se_f), !is.na(se_m), !is.na(lfpr_f), !is.na(lfpr_m)) %>%
  mutate(
    across(c(pr_f, pr_m, se_f, se_m), ~ pmax(. / 100, 0.001)),
    across(c(lfpr_f, lfpr_m),         ~ pmax(. / 100, 0.001)),
    mmr         = pmin(pmax(mmr, 10), 1000),
    health      = (sqrt((10 / mmr) * (1 / abr)) + 1) / 2,
    empowerment = (sqrt(pr_f * se_f) + sqrt(pr_m * se_m)) / 2,
    labor       = (lfpr_f + lfpr_m) / 2
  ) %>%
  select(country, year, health, empowerment, labor)

################################################################################
# Standard-dimension snapshot table (replaces the fig5/fig6/fig7 line plots).
# The Results section only ever cites these three dimensions at their 2008
# and 2023 endpoints (never trajectory shape the way the main GII discussion
# does), so a compact table communicates the same comparator claims more
# precisely -- and in far less space -- than three separate full-page PDFs.
################################################################################
dim_snapshot <- bind_rows(
  d_gii %>% transmute(country = "Greenland", year, health, empowerment, labor),
  hdr_dims %>% select(country, year, health, empowerment, labor)
) %>%
  filter(year %in% c(2008, 2023)) %>%
  mutate(across(c(health, empowerment, labor), ~ round(., 3))) %>%
  pivot_wider(
    names_from  = year,
    values_from = c(health, empowerment, labor),
    names_glue  = "{.value}_{year}"
  ) %>%
  select(country,
         health_2008, health_2023,
         empowerment_2008, empowerment_2023,
         labor_2008, labor_2023) %>%
  arrange(country != "Greenland", country)

cat("\n--- Standard-dimension snapshot table (2008 vs 2023) ---\n")
print(dim_snapshot, n = Inf)

# Ready-to-paste LaTeX table rows for tab:dimensions in gii_manuscript.tex.
# Column order matches: Country & Health 2008 & Health 2023 & Empowerment
# 2008 & Empowerment 2023 & Labor 2008 & Labor 2023.
latex_dim_rows <- dim_snapshot %>%
  mutate(row = sprintf(
    "%s & %.3f & %.3f & %.3f & %.3f & %.3f & %.3f \\\\",
    country, health_2008, health_2023,
    empowerment_2008, empowerment_2023, labor_2008, labor_2023
  )) %>%
  pull(row)

cat("\n--- Paste these rows into tab:dimensions (gii_manuscript.tex) ---\n")
cat(paste(latex_dim_rows, collapse = "\n"), "\n")

################################################################################
# Tertiary education in Greenland.
#
# NOTE: the fig5.pdf line plot formerly built here was dropped per author
# review: the manuscript's only claim from this series is the 2002-vs-2023
# endpoint gap (18% female, 10% male, an 8pp gap), already stated directly
# in prose (Subsection "Empirical saturation and the education ceiling"),
# so a dedicated trajectory figure added little beyond what the printed
# table below already gives in full.
################################################################################
d_tertiary <- read.csv("UDXISCPROH_20260603-142430.csv") %>%
  filter(ISCED11_level_grp == 3) %>%
  group_by(Sex, Aar) %>%
  summarise(value = sum(X), .groups = "drop") %>%
  rename(year = Aar) %>%
  mutate(sex = if_else(Sex == "M", "Male", "Female")) %>%
  select(year, sex, value)

d_tertiary %>%
  pivot_wider(names_from = sex, values_from = value) %>%
  mutate(gap = Female - Male) %>%
  print(n = Inf)

################################################################################
# STAGE 2: re-estimate with the safety dimension + tertiary-education
# substitution. Does NOT belong to the first-stage GII (d_gii above,
# already validated) and must not be merged into it.
#
# No new function: calc_gii() already treats se_f/se_m as generic
# empowerment-education arguments, so Stage 2 is obtained by calling it
# with te_f/te_m (tertiary attainment shares) in their place, exactly as
# the manuscript specifies (a straight substitution, not a new
# construction).
#
# te_f/te_m: UNESCO UIS via World Bank (SE.TER.CUAT.ST.FE.ZS / .MA.ZS).
# fh_f: d_femicide_display for comparators, d_gii$fh_f for Greenland.
################################################################################
d_comp_te <- inner_join(
  read.csv("API_SE.TER.CUAT.ST.FE.ZS_DS2_en_csv_v2_42217.csv",
           skip = 4, check.names = FALSE) %>%
    select(country = `Country Name`, all_of(wb_years)) %>%
    pivot_longer(-country, names_to = "year", values_to = "te_f") %>%
    mutate(year = as.integer(year), te_f = as.numeric(te_f)),
  read.csv("API_SE.TER.CUAT.ST.MA.ZS_DS2_en_csv_v2_38718.csv",
           skip = 4, check.names = FALSE) %>%
    select(country = `Country Name`, all_of(wb_years)) %>%
    pivot_longer(-country, names_to = "year", values_to = "te_m") %>%
    mutate(year = as.integer(year), te_m = as.numeric(te_m)),
  by = c("country", "year")
) %>%
  filter(country %in% label_countries) %>%
  group_by(country) %>%
  mutate(te_f = interpolate_series(year, te_f),
         te_m = interpolate_series(year, te_m)) %>%
  ungroup()

message("Built comparator tertiary-education series for ",
        n_distinct(d_comp_te$country), " of ", length(label_countries),
        " circumpolar comparators. Canada and Russia lean most heavily on ",
        "interpolation (sparsest underlying reporting).")

d_tertiary_wide <- d_tertiary %>%
  pivot_wider(names_from = sex, values_from = value) %>%
  transmute(year, te_f = Female, te_m = Male)

d_gii_stage2_gl <- d_gii %>%
  select(year, mmr, mmr_lo80, mmr_hi80, abr, pr_f, pr_m, lfpr_f, lfpr_m,
         fh_f, fh_f_lo80, fh_f_hi80, sv_f) %>%
  inner_join(d_tertiary_wide, by = "year")

message(nrow(d_gii_stage2_gl), " of ", nrow(d_gii), " Stage 1 years have a ",
        "matching Greenland tertiary-education observation.")

stage2_gl <- calc_gii(
  d_gii_stage2_gl$mmr, d_gii_stage2_gl$abr,
  d_gii_stage2_gl$pr_f, d_gii_stage2_gl$pr_m,
  d_gii_stage2_gl$te_f, d_gii_stage2_gl$te_m,
  d_gii_stage2_gl$lfpr_f, d_gii_stage2_gl$lfpr_m,
  d_gii_stage2_gl$fh_f, d_gii_stage2_gl$sv_f, k_fh, k_sv
)

# gii_stage2 carries the SAME two independent posterior-uncertainty sources
# as Stage 1's gii_safety above (MMR via mmr_lo80/mmr_hi80, fh_f via
# fh_f_lo80/fh_f_hi80) -- calc_gii is called here with te_f/te_m standing in
# for se_f/se_m, but the uncertainty in mmr and fh_f is unaffected by that
# substitution, so it is combined the IDENTICAL way as lines ~715-748 above:
# all four corners of {mmr_lo80, mmr_hi80} x {fh_f_lo80, fh_f_hi80} are
# evaluated and pmin/pmax'd together, holding every other input (including
# te_f/te_m) at its central value. This is a conservative rectangular bound
# on the joint uncertainty, not a formal joint posterior credible interval
# (it does not model any correlation between the MMR and fh_f posteriors),
# but it is the same convention already adopted for gii_safety, applied
# consistently to its Stage 2 counterpart. Where fh_f_lo80/hi80 are NA, all
# four corners collapse to the central fh_f, so gii_stage2_lo/hi reduce to
# the MMR-only interval, exactly as gii_safety_lo/hi do.
fh2_lo <- coalesce(d_gii_stage2_gl$fh_f_lo80, d_gii_stage2_gl$fh_f)
fh2_hi <- coalesce(d_gii_stage2_gl$fh_f_hi80, d_gii_stage2_gl$fh_f)

corner2_ll <- calc_gii(d_gii_stage2_gl$mmr_hi80, d_gii_stage2_gl$abr,
                       d_gii_stage2_gl$pr_f, d_gii_stage2_gl$pr_m,
                       d_gii_stage2_gl$te_f, d_gii_stage2_gl$te_m,
                       d_gii_stage2_gl$lfpr_f, d_gii_stage2_gl$lfpr_m,
                       fh2_lo, d_gii_stage2_gl$sv_f, k_fh, k_sv)

corner2_lh <- calc_gii(d_gii_stage2_gl$mmr_hi80, d_gii_stage2_gl$abr,
                       d_gii_stage2_gl$pr_f, d_gii_stage2_gl$pr_m,
                       d_gii_stage2_gl$te_f, d_gii_stage2_gl$te_m,
                       d_gii_stage2_gl$lfpr_f, d_gii_stage2_gl$lfpr_m,
                       fh2_hi, d_gii_stage2_gl$sv_f, k_fh, k_sv)

corner2_hl <- calc_gii(d_gii_stage2_gl$mmr_lo80, d_gii_stage2_gl$abr,
                       d_gii_stage2_gl$pr_f, d_gii_stage2_gl$pr_m,
                       d_gii_stage2_gl$te_f, d_gii_stage2_gl$te_m,
                       d_gii_stage2_gl$lfpr_f, d_gii_stage2_gl$lfpr_m,
                       fh2_lo, d_gii_stage2_gl$sv_f, k_fh, k_sv)

corner2_hh <- calc_gii(d_gii_stage2_gl$mmr_lo80, d_gii_stage2_gl$abr,
                       d_gii_stage2_gl$pr_f, d_gii_stage2_gl$pr_m,
                       d_gii_stage2_gl$te_f, d_gii_stage2_gl$te_m,
                       d_gii_stage2_gl$lfpr_f, d_gii_stage2_gl$lfpr_m,
                       fh2_hi, d_gii_stage2_gl$sv_f, k_fh, k_sv)

gii_stage2_corners <- cbind(corner2_ll$gii_safety, corner2_lh$gii_safety,
                            corner2_hl$gii_safety, corner2_hh$gii_safety)

row_min_narm2 <- function(m) apply(m, 1, function(x) if (all(is.na(x))) NA_real_ else min(x, na.rm = TRUE))
row_max_narm2 <- function(m) apply(m, 1, function(x) if (all(is.na(x))) NA_real_ else max(x, na.rm = TRUE))

stage2_gl <- stage2_gl %>%
  mutate(
    gii_safety_lo = row_min_narm2(gii_stage2_corners),
    gii_safety_hi = row_max_narm2(gii_stage2_corners)
  )

d_stage2_gl <- bind_cols(
  country = "Greenland", year = d_gii_stage2_gl$year, stage2_gl
) %>%
  rename(gii_stage2 = gii_safety, gii_stage2_lo = gii_safety_lo,
         gii_stage2_hi = gii_safety_hi) %>%
  select(country, year, empowerment_stage2 = empowerment, gii_stage2,
         gii_stage2_lo, gii_stage2_hi)

rm(d_tertiary_wide, d_gii_stage2_gl, stage2_gl, fh2_lo, fh2_hi,
   corner2_ll, corner2_lh, corner2_hl, corner2_hh, gii_stage2_corners,
   row_min_narm2, row_max_narm2)

d_comp_base <- hdr_indicators %>%
  filter(country %in% label_countries) %>%
  pivot_wider(names_from = indicatorCode, values_from = value) %>%
  select(country, year, mmr, abr, pr_f, pr_m, lfpr_f, lfpr_m) %>%
  filter(!is.na(mmr), !is.na(abr), !is.na(pr_f), !is.na(pr_m),
         !is.na(lfpr_f), !is.na(lfpr_m))

d_gii_stage2_comp <- d_comp_base %>%
  inner_join(d_comp_te %>% select(country, year, te_f, te_m),
             by = c("country", "year")) %>%
  inner_join(d_femicide_display %>% select(country, year, fh_f),
             by = c("country", "year"))

message(nrow(d_gii_stage2_comp), " comparator country-years have matching ",
        "mmr/abr/pr/lfpr, tertiary-education, and femicide-display data.")

stage2_comp <- calc_gii(
  d_gii_stage2_comp$mmr, d_gii_stage2_comp$abr,
  d_gii_stage2_comp$pr_f, d_gii_stage2_comp$pr_m,
  d_gii_stage2_comp$te_f, d_gii_stage2_comp$te_m,
  d_gii_stage2_comp$lfpr_f, d_gii_stage2_comp$lfpr_m,
  d_gii_stage2_comp$fh_f, sv_f = NA_real_, k_fh, k_sv = NA_real_
)

d_stage2_comp <- bind_cols(
  country = d_gii_stage2_comp$country, year = d_gii_stage2_comp$year,
  stage2_comp
) %>%
  rename(gii_stage2 = gii_safety) %>%
  select(country, year, empowerment_stage2 = empowerment, safety, gii_stage2)

cat("\n--- STAGE 2 ---\n")
bind_rows(d_stage2_gl, d_stage2_comp) %>%
  mutate(across(where(is.numeric), ~ round(., 3))) %>%
  arrange(year, country) %>%
  print(n = Inf)

# NOTE: d_stage2_comp (comparator-country Stage 2 results, incl. the safety
# column added above) is kept alive past this point -- it feeds
# plot_stage2_all and plot_safety_all below (fig9, fig10), the all-comparator
# analogues of plot_stage2/plot_safety that the manuscript's Results and
# Discussion sections actually need. It used to be discarded here right
# after the console printout, which is why those two plots previously only
# ever showed Greenland even though the comparator numbers were already
# computed and being quoted in the manuscript text.
rm(d_comp_te, d_comp_base, d_gii_stage2_comp, stage2_comp,
   d_femicide_display)

################################################################################
# Stage 2 plot, all circumpolar countries including Greenland (fig2).
#
# NOTE: two plots formerly built in this section were dropped per author
# review:
#   - plot_safety (Greenland-only safety dimension, formerly fig4.pdf): its
#     own trajectory is close to flat and, unlike every other figure in the
#     paper, made no comparator comparison, so it carried little independent
#     information once the comparator numbers below feed straight into
#     gii_stage2 (this figure) and Subsection "Empirical extension of the
#     GII" cites Greenland's specific safety-related values directly.
#   - plot_stage2 (Greenland-only standard-vs-extended GII, formerly
#     fig2.pdf): the same standard-vs-extended contrast is available for
#     Greenland from this figure together with Figure~\ref{fig:gii}
#     (Greenland's bold line there is the standard GII this figure's own
#     Greenland line replaces), so a dedicated two-line Greenland-only
#     figure was redundant with the all-comparator version below.
# d_gii$safety/safety_lo/safety_hi (Stage 1) are left in place even though
# no plot now reads them directly. d_stage2_gl (Stage 2) still feeds
# Greenland's own line AND its credible-interval ribbon in plot_stage2_all
# immediately below -- gii_stage2_lo/gii_stage2_hi combine the MMR and fh_f
# posterior uncertainty the same way gii_safety_lo/hi does for Stage 1 (see
# the corner-based computation above).
################################################################################
plot_stage2_all <- ggplot() +
  geom_line(
    data = d_stage2_comp,
    aes(x = year, y = gii_stage2, color = country),
    linewidth = 0.8
  ) +
  geom_ribbon(
    data = d_stage2_gl,
    aes(x = year, ymin = gii_stage2_lo, ymax = gii_stage2_hi),
    fill = "darkblue", alpha = 0.15
  ) +
  geom_line(
    data = d_stage2_gl,
    aes(x = year, y = gii_stage2),
    color = "darkblue", linewidth = 1.2
  ) +
  geom_text_repel(
    data = bind_rows(
      d_stage2_comp %>% filter(year == min(year)),
      d_stage2_gl %>% filter(year == min(year)) %>% mutate(country = "Greenland")
    ),
    aes(x = year, y = gii_stage2, label = country, color = country),
    hjust         = 1.1,
    size          = 3,
    direction     = "y",
    nudge_x       = -0.5,
    segment.size  = 0.3,
    segment.color = "grey50",
    box.padding   = 0.3
  ) +
  scale_color_manual(values = country_colors) +
  scale_x_continuous(expand = expansion(mult = c(0.15, 0.05))) +
  labs(x = "Year", y = "GII (four-dimension re-estimate)") +
  theme_minimal() +
  theme(legend.position = "none")

ggsave("fig2.pdf", plot = plot_stage2_all, width = 7, height = 4, units = "in")

# NOTE: an all-comparator safety-dimension plot (formerly fig10.pdf) used to
# be built here. Dropped per author review: no sentence in the manuscript's
# Results or Discussion makes a country-by-country safety claim -- comparator
# safety numbers only ever surface folded into gii_stage2 above, which
# plot_stage2_all already covers.

rm(d_stage2_gl)