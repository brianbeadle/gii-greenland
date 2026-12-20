################################################################################
# Project: Gender Inequality Index for Greenland, 2008-2023
# Author: Anonymized for peer review
# Last update: 20.12.26
################################################################################

# Clear environment and load packages
rm(list = ls())
library(tidyverse)
library(readxl)
library(brms)
library(cmdstanr)
library(countrycode)
options(brms.backend = "cmdstanr")

# Set working drive here!
setwd("C:/Users/brbe/Documents/GitHub/gii-greenland")

################################################################################
# Data prep and indicator calculations
################################################################################

# Setting observation period
years <- 2008:2023

# Adolescent birth rate
d_abr <- read.csv("BEXFERT_20260518-130702.csv") %>%
  group_by(year = taar) %>% summarise(births = sum(X)) %>%
  left_join(read.csv("BEXST6_20260518-131114.csv") %>%
              group_by(year = time) %>% summarise(pop = sum(X)),
            by = "year") %>%
  transmute(year, abr = 1000 * births / pop)

# Maternal mortality ratio, Bayesian GAM (see Methods)
d_mmr <- read.csv("greenland-births-deaths.csv") %>%
  mutate(mmr         = 1e5 * deaths / births,
         pooled_rate = 1e5 * (sum(deaths) + 3/8) / sum(births),
         obs_se      = sqrt(1e5 * pooled_rate / births))

who <- read.csv("AC597B1_ALL_LATEST.csv") %>%
  transmute(year = as.numeric(DIM_TIME), mmr = as.numeric(RATE_PER_100000_N),
            country = GEO_NAME_SHORT,
            iso3 = suppressWarnings(countrycode(GEO_NAME_SHORT,
                                                "country.name", "iso3c"))) %>%
  filter(!is.na(iso3), !is.na(mmr), year >= 1985, year <= 2023) %>%
  distinct(iso3, year, .keep_all = TRUE) %>%
  group_by(iso3) %>% filter(n() >= 20) %>% ungroup()

make_prior <- function(iso) {
  st <- who %>% filter(iso3 %in% iso) %>% group_by(country) %>%
    summarise(m = mean(mmr), s = sd(mmr))
  list(countries = st$country, mu0 = median(st$m),
       tau0 = sd(st$m) / sqrt(3), tau_bar = mean(st$s))
}

# Main prior: the reference sample of Author (2026), i.e. countries classified
# as high income in every classified year for data years 1985-2023 (World
# Bank classification of the following year), with 20 or more WHO estimates
iso_hi_ref <- read_excel("CLASS_hist_2025_07_01.xlsx", sheet = "list",
                         guess_max = 10000) %>%
  filter(year - 1 >= 1985, year - 1 <= 2023, !is.na(income),
         income != "Unclassified") %>%
  group_by(country) %>% summarise(hi = all(income == "High income")) %>%
  filter(hi, country %in% who$iso3) %>% pull(country)

# Sensitivity prior: four small high-income states documented to send
# patients abroad for specialized care (sources in the README)
iso_abroad <- c("AND", "BRN", "ISL", "SMR")

# Sensitivity priors: 5, 8, and 12 countries closest to Greenland
# Indicators for comparison: life expectancy and ABR
mean_2008_2023 <- function(df) df %>% group_by(iso3) %>%
  summarise(n = sum(!is.na(value)), value = mean(value, na.rm = TRUE)) %>%
  filter(n >= 8) %>%
  select(-n)

wb_le <- read.csv(list.files(pattern = "^API_SP\\.DYN\\.LE00\\.IN_.*\\.csv$"),
                  skip = 4, check.names = FALSE) %>%
  select(iso3 = `Country Code`, any_of(as.character(years))) %>%
  pivot_longer(-iso3) %>% mean_2008_2023() %>% rename(le = value)

hdr_abr <- read_excel("hdr-data.xlsx") %>%
  filter(indicatorCode == "abr", as.numeric(year) %in% years) %>%
  transmute(iso3 = countryIsoCode, value = as.numeric(value)) %>%
  mean_2008_2023() %>% rename(abr = value)

match <- wb_le %>%
  inner_join(bind_rows(filter(hdr_abr, iso3 != "GRL"),
                       tibble(iso3 = "GRL",
                              abr = mean(d_abr$abr[d_abr$year %in% years]))),
             by = "iso3") %>%
  mutate(log_abr = log(pmax(abr, 0.5)))

gl   <- filter(match, iso3 == "GRL")
pool <- filter(match, iso3 %in% who$iso3, iso3 != "GRL")
z    <- function(x, ref) (x - mean(ref)) / sd(ref)

nearest <- pool %>%
  mutate(d = sqrt((z(le, pool$le) - z(gl$le, pool$le))^2 +
                    (z(log_abr, pool$log_abr) - z(gl$log_abr,
                                                  pool$log_abr))^2)) %>%
  arrange(d) %>% pull(iso3)

priors <- list(main       = make_prior(iso_hi_ref),
               abroad_4   = make_prior(iso_abroad),
               matched_8  = make_prior(nearest[1:8]),
               matched_5  = make_prior(nearest[1:5]),
               matched_12 = make_prior(nearest[1:12]),
               vague      = list(mu0 = 0, tau0 = 100, tau_bar = 50))

fit_bgam <- function(p) {
  brm(bf(mmr | se(obs_se, sigma = TRUE) ~ s(year, bs = "tp", k = 10)),
      data = d_mmr, family = gaussian(),
      prior = c(prior_string(sprintf("student_t(3, %.1f, %.1f)",
                                     p$mu0, p$tau0), class = "Intercept"),
                prior(normal(0, 20), class = sds),
                prior_string(sprintf("student_t(3, 0, %.1f)",
                                     p$tau_bar), class = "sigma")),
      chains = 4, cores = 4,
      iter = 2000, warmup = 1000,
      seed = 44,
      control = list(adapt_delta = 0.99, max_treedepth = 12))
}

fits  <- lapply(priors, fit_bgam)
draws <- lapply(fits, function(f) fitted(f, summary = FALSE))
mmr_summary <- function(dr) tibble(year = d_mmr$year, mmr = colMeans(dr),
                                   mmr_lo = apply(dr, 2, quantile, 0.1),
                                   mmr_hi = apply(dr, 2, quantile, 0.9))

diagnostics <- c(divergent = sum(nuts_params(fits$main,
                                             pars = "divergent__")$Value),
                 rhat_max  = max(rhat(fits$main), na.rm = TRUE))

# Probability that the MMR rose, with its Monte Carlo error
d_up <- draws$main[, d_mmr$year == 2023] > draws$main[, d_mmr$year == 2008]
prob_up <- mean(d_up)
prob_up_mcse <- posterior::mcse_mean(matrix(as.numeric(d_up), ncol = 4))

# Education: the table has no level below ISCED 2, so the share is 100
d_se <- tibble(year = years, se_f = 100, se_m = 100)

# Parliament: transcribed lists, changes and corrections from the annual reports
d_parl <- read.csv("greenland-parliament.csv")

# Members listed or on leave on 31 December, minus substitutes, then corrected
holders_from_lists <- function(y) {
  s <- filter(d_parl, year == y)
  filter(s, list %in% c("listed", "leave")) %>%
    distinct(name, .keep_all = TRUE) %>%
    filter(!name %in% s$name[s$list %in% c("substitute", "remove")]) %>%
    bind_rows(filter(s, list == "add")) %>%
    select(name, party)
}

# Previous year's seat holders with the recorded seat changes applied
apply_changes <- function(h, y) {
  ch <- filter(d_parl, year == y, list == "change")
  stopifnot(all(ch$replaces %in% h$name))
  h$name[match(ch$replaces, h$name)] <- ch$name
  h
}

# Seat holders on 31 December of each year from that year's annual report
d_holders <- map(set_names(years), holders_from_lists) %>%
  bind_rows(.id = "year") %>%
  mutate(year = as.integer(year)) %>%
  arrange(year)

# Check that each year-end list equals the previous one plus recorded changes
roll_years <- c(2010:2012, 2015:2017, 2019:2020, 2022:2023)
check_changes <- map_dfr(roll_years, function(y) {
  rolled <- apply_changes(filter(d_holders, year == y - 1), y)
  listed <- filter(d_holders, year == y)
  tibble(year = y, name = c(setdiff(rolled$name, listed$name),
                            setdiff(listed$name, rolled$name)))
})
stopifnot(nrow(check_changes) == 0)

# Party totals against the printed seat distributions (expected to differ only
# where a substitute changed party, Anders Olsen in 2010-2012 and Knud
# Mathiassen in 2023)
d_mandates <- filter(d_parl, list == "mandates") %>%
  transmute(year, party, printed = seats)
check_mandates <- count(d_holders, year, party, name = "derived") %>%
  filter(year %in% d_mandates$year) %>%
  full_join(d_mandates, by = c("year", "party")) %>%
  filter(is.na(printed) | is.na(derived) | printed != derived)

# Women and men holding a seat on 31 December
d_pr <- d_holders %>%
  left_join(distinct(filter(d_parl, sex != ""), name, sex), by = "name") %>%
  group_by(year) %>%
  summarise(seats = n_distinct(name), seats_f = sum(sex == "F"),
            seats_m = sum(sex == "M")) %>%
  mutate(pr_f = 100 * seats_f / seats, pr_m = 100 * seats_m / seats)
stopifnot(all(d_pr$seats == 31), all(d_pr$seats_f + d_pr$seats_m == 31),
          nrow(d_holders) == 31 * length(years), setequal(d_pr$year, years))

# Employment: link the old series (2008-2020) to the new level using overlap
d_lab_old <- read.csv("ARXBFB5_old_20261209-004249.csv") %>%
  transmute(year = time + 2008, sex = if_else(gender == 1, "M", "F"), X)

d_lab_new <- read.csv("ARXBFB05_20261209-004249.csv") %>%
  transmute(year = aar, sex = if_else(sex == "M", "M", "F"), X)

d_link <- inner_join(d_lab_old, d_lab_new, by = c("year", "sex"),
                     suffix = c("_old", "_new")) %>%
  group_by(sex) %>% summarise(factor = mean(X_new / X_old))

d_lab <- bind_rows(filter(d_lab_old, year < 2016) %>%
                     left_join(d_link, by = "sex") %>%
                     transmute(year, sex, X = X * factor),
                   d_lab_new) %>%
  pivot_wider(names_from = sex, values_from = X) %>%
  rename(lfpr_m = M, lfpr_f = F)

################################################################################
# GII calculation using UNDP 2025 Technical Notes
################################################################################

calc_gii <- function(mmr, abr, pr_f, pr_m, se_f, se_m, lfpr_f, lfpr_m) {
  mmr <- pmin(pmax(mmr, 10), 1000)
  f <- function(x) pmax(x / 100, 0.001)
  pr_f <- f(pr_f); pr_m <- f(pr_m); se_f <- f(se_f); se_m <- f(se_m)
  lfpr_f <- f(lfpr_f); lfpr_m <- f(lfpr_m)
  h_f <- sqrt((10 / mmr) * (1 / abr))
  health <- (h_f + 1) / 2
  empowerment <- (sqrt(pr_f * se_f) + sqrt(pr_m * se_m)) / 2
  labor <- (lfpr_f + lfpr_m) / 2
  g_f <- (h_f * sqrt(pr_f * se_f) * lfpr_f)^(1/3)
  g_m <- (sqrt(pr_m * se_m) * lfpr_m)^(1/3)
  harm <- 2 / (1 / g_f + 1 / g_m)
  tibble(gii = 1 - harm / (health * empowerment * labor)^(1/3),
         health, empowerment, labor)
}

gii_at <- function(x, m) calc_gii(m, x$abr, x$pr_f, x$pr_m, x$se_f, x$se_m,
                                  x$lfpr_f, x$lfpr_m)

# Validation against UNDP's published 2022 values for all countries
d_val <- read_excel("hdr-data.xlsx") %>%
  filter(as.numeric(year) == 2022) %>%
  mutate(value = as.numeric(value)) %>%
  select(country, indicatorCode, value) %>%
  pivot_wider(names_from = indicatorCode, values_from = value) %>%
  drop_na(gii, mmr, abr, pr_f, pr_m, se_f, se_m, lfpr_f, lfpr_m)
dev_2022   <- abs(d_val$gii - gii_at(d_val, d_val$mmr)$gii)
validation <- c(n = nrow(d_val), mad = mean(dev_2022), max = max(dev_2022))

# Greenland, 2008-2023
d <- d_abr %>%
  inner_join(mmr_summary(draws$main), by = "year") %>%
  inner_join(d_se, by = "year") %>%
  inner_join(d_pr, by = "year") %>%
  inner_join(d_lab, by = "year") %>%
  filter(year %in% years)
lo <- gii_at(d, d$mmr_lo); hi <- gii_at(d, d$mmr_hi)
d <- bind_cols(d, gii_at(d, d$mmr)) %>%
  mutate(gii_lo = pmin(lo$gii, hi$gii), gii_hi = pmax(lo$gii, hi$gii),
         health_lo = pmin(lo$health, hi$health),
         health_hi = pmax(lo$health, hi$health))

d23 <- filter(d, year == 2023)
counterfactual <- gii_at(d23, d$mmr[d$year == 2008])   # 2023 with the 2008 MMR

# Bound on the indicator substitutions: 2023 GII with complete parity in
# employment and parliamentary seats (the index is invariant to rescaling
# both sexes' values by a common factor, so only the female/male ratio matters)
parity_2023 <- gii_at(mutate(d23, lfpr_f = lfpr_m, pr_f = 50, pr_m = 50),
                      d23$mmr)$gii

# Sensitivity to the parliament count: GII with one woman fewer or one more
parliament_pm1 <- map_dfr(c(2008, 2023), function(y) {
  x <- filter(d, year == y)
  tibble(year = y, gii = x$gii,
         minus_one = gii_at(mutate(x, pr_f = pr_f - 100 / 31,
                                   pr_m = pr_m + 100 / 31), x$mmr)$gii,
         plus_one  = gii_at(mutate(x, pr_f = pr_f + 100 / 31,
                                   pr_m = pr_m - 100 / 31), x$mmr)$gii)
})

# Comparators (UNDP published values)
comparators <- c("Canada", "United States", "Russian Federation", "Denmark",
                 "Norway", "Sweden", "Finland", "Iceland")
hdr <- read_excel("hdr-data.xlsx") %>%
  mutate(year = as.numeric(year), value = as.numeric(value)) %>%
  filter(country %in% comparators, year %in% years) %>%
  select(country, indicatorCode, year, value) %>%
  pivot_wider(names_from = indicatorCode, values_from = value)
hdr <- bind_cols(hdr, select(gii_at(hdr, hdr$mmr), -gii))

# Validation over time: recomputed vs published GII for the comparators
dev_comp <- abs(hdr$gii - gii_at(hdr, hdr$mmr)$gii)
validation_comparators <- c(n = sum(!is.na(dev_comp)),
                            mad = mean(dev_comp, na.rm = TRUE),
                            max = max(dev_comp, na.rm = TRUE))

ranking <- bind_rows(transmute(d, country = "Greenland", year, gii),
                     select(hdr, country, year, gii)) %>%
  group_by(year) %>% summarise(highest = country[which.max(gii)])

next_highest_2023 <- max(hdr$gii[hdr$year == 2023], na.rm = TRUE)

# Years in which Greenland's lower bound exceeds every comparator
d_max_comp <- hdr %>% group_by(year) %>%
  summarise(max_gii = max(gii, na.rm = TRUE))
years_credible <- d %>% left_join(d_max_comp, by = "year") %>%
  filter(gii_lo > max_gii) %>% pull(year)

# Reference group: countries classified as high income by the World Bank for
# 2023 with a published GII in both 2008 and 2023 (income year = data year),
# with their indicators for every year of the study period
d_income <- read_excel("CLASS_hist_2025_07_01.xlsx", sheet = "list",
                       guess_max = 10000) %>%
  transmute(iso3 = country, year = year - 1, income)
greenland_income <- filter(d_income, iso3 == "GRL", year %in% years) %>%
  count(income)
iso_hi_2023 <- filter(d_income, year == 2023, income == "High income")$iso3

d_ref <- read_excel("hdr-data.xlsx") %>%
  mutate(year = as.numeric(year), value = as.numeric(value)) %>%
  filter(year %in% years, countryIsoCode %in% iso_hi_2023) %>%
  select(iso3 = countryIsoCode, country, indicatorCode, year, value) %>%
  pivot_wider(names_from = indicatorCode, values_from = value) %>%
  group_by(iso3) %>%
  filter(any(year == 2008 & !is.na(gii)),
         any(year == 2023 & !is.na(gii))) %>%
  ungroup()

# Greenland's rank in the reference group (n includes Greenland; 1 = most
# favourable: lowest GII, MMR and ABR, highest female share of seats)
ref_rank <- map_dfr(c(2008, 2023), function(y) {
  r <- filter(d_ref, year == y)
  x <- filter(d, year == y)
  below <- function(v, g) 1 + sum(v < g, na.rm = TRUE)
  tibble(year = y, n = nrow(r) + 1,
         gii = below(r$gii, x$gii), gii_lo = below(r$gii, x$gii_lo),
         gii_hi = below(r$gii, x$gii_hi), mmr = below(r$mmr, x$mmr),
         abr = below(r$abr, x$abr), pr_f = below(-r$pr_f, -x$pr_f))
})

# Interquartile range of the reference group for each indicator (data frame,
# so the quartiles print with enough digits to round for Table 1)
ref_iqr <- d_ref %>%
  filter(year %in% c(2008, 2023)) %>%
  transmute(year, gii, mmr, abr, pr_f, se_ratio = se_f / se_m,
            lfpr_ratio = lfpr_f / lfpr_m) %>%
  pivot_longer(-year, names_to = "indicator") %>%
  group_by(year, indicator) %>%
  summarise(q25 = quantile(value, 0.25, na.rm = TRUE),
            q75 = quantile(value, 0.75, na.rm = TRUE),
            n = sum(!is.na(value)), .groups = "drop") %>%
  as.data.frame()

mmr_threshold <- if (gii_at(d23, 10)$gii > next_highest_2023) NA else
  uniroot(function(m) gii_at(d23, m)$gii - next_highest_2023, c(10, 1000))$root

sensitivity <- imap_dfr(draws, function(dr, nm) {
  s <- filter(mmr_summary(dr), year == 2023)
  tibble(prior = nm, mmr = s$mmr, mmr_lo = s$mmr_lo, mmr_hi = s$mmr_hi,
         gii = gii_at(d23, s$mmr)$gii)
})

################################################################################
# Table 1
################################################################################

# GII and component indicators, 2008 and 2023: Greenland, the comparators,
# and the median of the reference group
table1 <- bind_rows(mutate(d, country = "Greenland"), hdr,
                    mutate(d_ref, country = "High-income median")) %>%
  filter(year %in% c(2008, 2023)) %>%
  group_by(country, year) %>%
  summarise(across(c(gii, mmr, abr, pr_f), \(x) median(x, na.rm = TRUE)),
            se_ratio = median(se_f / se_m, na.rm = TRUE),
            lfpr_ratio = median(lfpr_f / lfpr_m, na.rm = TRUE),
            n = n(), .groups = "drop") %>%
  mutate(country = factor(country, levels = c("Greenland", sort(comparators),
                                              "High-income median"))) %>%
  arrange(country) %>%
  transmute(country, year, n, gii = round(gii, 3), mmr = round(mmr),
            abr = round(abr), pr_f = round(pr_f, 1),
            se_ratio = round(se_ratio, 2),
            lfpr_ratio = round(lfpr_ratio, 2)) %>%
  pivot_wider(names_from = year,
              values_from = c(n, gii, mmr, abr, pr_f, se_ratio, lfpr_ratio)) %>%
  as.data.frame()

# Table 1, panel A: Greenland by year, with the highest Arctic comparator and
# the median of, and Greenland's rank in, the reference group
table1_annual <- d %>%
  left_join(hdr %>% group_by(year) %>%
              summarise(arctic_max = max(gii, na.rm = TRUE),
                        arctic_max_country = country[which.max(gii)]),
            by = "year") %>%
  left_join(d_ref %>% group_by(year) %>%
              summarise(ref_median = median(gii, na.rm = TRUE),
                        ref_n = sum(!is.na(gii))),
            by = "year") %>%
  mutate(ref_rank = map2_dbl(year, gii, \(y, g)
                             1 + sum(d_ref$gii[d_ref$year == y] < g,
                                     na.rm = TRUE))) %>%
  transmute(year, gii = round(gii, 3), gii_lo = round(gii_lo, 3),
            gii_hi = round(gii_hi, 3), mmr = round(mmr),
            mmr_lo = round(mmr_lo), mmr_hi = round(mmr_hi), abr = round(abr),
            pr_f = round(pr_f, 1), lfpr_ratio = round(lfpr_f / lfpr_m, 2),
            arctic_max = round(arctic_max, 3), arctic_max_country,
            ref_median = round(ref_median, 3), ref_n, ref_rank) %>%
  as.data.frame()

# Greenland's 80% CIs for the table
table1_ci <- filter(d, year %in% c(2008, 2023)) %>%
  transmute(year, gii_lo = round(gii_lo, 3), gii_hi = round(gii_hi, 3),
            mmr_lo = round(mmr_lo), mmr_hi = round(mmr_hi))

# Values reported in the paper

list(registered     = c(deaths = sum(d_mmr$deaths), births = sum(d_mmr$births),
                        first = min(d_mmr$year), last = max(d_mmr$year)),
     registered_study = c(deaths = sum(d_mmr$deaths[d_mmr$year %in% years]),
                          births = sum(d_mmr$births[d_mmr$year %in% years])),
     employment_link = d_link,
     parliament     = select(d_pr, year, seats, seats_f, pr_f),
     check_mandates = check_mandates,
     parliament_pm1 = parliament_pm1,
     priors         = priors,
     diagnostics    = diagnostics,
     validation     = validation,
     validation_comparators = validation_comparators,
     greenland      = d,
     annual         = d %>%
       transmute(year, gii = round(gii, 3),
                 gii_lo = round(gii_lo, 3),
                 gii_hi = round(gii_hi, 3),
                 mmr = round(mmr, 1),
                 mmr_lo = round(mmr_lo, 1),
                 mmr_hi = round(mmr_hi, 1)) %>%
       as.data.frame(),
     table1_annual  = table1_annual,
     table1         = table1,
     table1_ci      = table1_ci,
     ranking        = ranking,
     comparators    = filter(hdr, year %in% c(2008, 2023)) %>%
       select(country, year, gii, mmr, abr),
     counterfactual = counterfactual,
     parity_2023    = parity_2023,
     prob_mmr_up    = prob_up,
     prob_up_mcse   = prob_up_mcse,
     sensitivity    = sensitivity,
     mmr_threshold  = mmr_threshold,
     years_credible = years_credible,
     greenland_income = greenland_income,
     ref_rank       = ref_rank,
     ref_iqr        = ref_iqr)
print(select(filter(d, year %in% c(2008, 2023)), year, gii, gii_lo, gii_hi,
             lfpr_f, lfpr_m))
cmdstan_version()
sessionInfo()