# Gender Inequality Index for Greenland, 2008-2023
# Brian Beadle
library(tidyverse)
library(readxl)
library(ggrepel)
library(patchwork)
library(brms)
library(cmdstanr)
library(countrycode)
options(brms.backend = "cmdstanr")
setwd("C:/Users/beadl/Documents/GitHub/gii-greenland")

years <- 2008:2023

# Adolescent birth rate --------------------------------------------------------
d_abr <- read.csv("BEXFERT_20260518-130702.csv") %>%
  group_by(year = taar) %>% summarise(births = sum(X)) %>%
  left_join(read.csv("BEXST6_20260518-131114.csv") %>%
              group_by(year = time) %>% summarise(pop = sum(X)), by = "year") %>%
  transmute(year, abr = 1000 * births / pop)

# Maternal mortality ratio, Bayesian GAM (Beadle 2026) --------------------------
d_mmr <- read.csv("greenland-births-deaths.csv") %>%
  mutate(mmr         = 1e5 * deaths / births,
         pooled_rate = 1e5 * (sum(deaths) + 3/8) / sum(births),
         obs_se      = sqrt(1e5 * pooled_rate / births))

who <- read.csv("AC597B1_ALL_LATEST.csv") %>%
  transmute(year = as.numeric(DIM_TIME), mmr = as.numeric(RATE_PER_100000_N),
            country = GEO_NAME_SHORT,
            iso3 = suppressWarnings(countrycode(GEO_NAME_SHORT, "country.name", "iso3c"))) %>%
  filter(!is.na(iso3), !is.na(mmr)) %>%
  distinct(iso3, year, .keep_all = TRUE) %>%
  group_by(iso3) %>% filter(n() >= 20) %>% ungroup()

make_prior <- function(iso) {
  st <- who %>% filter(iso3 %in% iso) %>% group_by(country) %>%
    summarise(m = mean(mmr), s = sd(mmr))
  list(countries = st$country, mu0 = median(st$m),
       tau0 = sd(st$m) / sqrt(3), tau_bar = mean(st$s))
}

# Main prior: high income 1985-2023 and institutionally dependent or isolated
candidates <- c("Andorra", "Monaco", "San Marino", "Nauru", "Antigua and Barbuda",
                "Bahamas", "Barbados", "Brunei Darussalam", "Cyprus", "Iceland",
                "Malta", "Seychelles", "Palau")
high_income <- read_excel("CLASS_hist_2025_07_01.xlsx", sheet = "list") %>%
  filter(year - 1 >= 1985, year - 1 <= 2023, !is.na(income), income != "Unclassified") %>%
  group_by(country_name) %>% summarise(hi = all(income == "High income")) %>%
  filter(hi) %>% pull(country_name)
iso_main <- countrycode(candidates[recode(candidates, Bahamas = "Bahamas, The") %in% high_income],
                        "country.name", "iso3c")

# Sensitivity priors: 5, 8, and 12 countries closest to Greenland in life
# expectancy and ABR
mean_2008_2023 <- function(df) df %>% group_by(iso3) %>%
  summarise(n = sum(!is.na(value)), value = mean(value, na.rm = TRUE)) %>%
  filter(n >= 8) %>% select(-n)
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
                       tibble(iso3 = "GRL", abr = mean(d_abr$abr[d_abr$year %in% years]))),
             by = "iso3") %>%
  mutate(log_abr = log(pmax(abr, 0.5)))
gl   <- filter(match, iso3 == "GRL")
pool <- filter(match, iso3 %in% who$iso3, iso3 != "GRL")
z    <- function(x, ref) (x - mean(ref)) / sd(ref)
nearest <- pool %>%
  mutate(d = sqrt((z(le, pool$le) - z(gl$le, pool$le))^2 +
                    (z(log_abr, pool$log_abr) - z(gl$log_abr, pool$log_abr))^2)) %>%
  arrange(d) %>% pull(iso3)

priors <- list(main       = make_prior(iso_main),
               matched_8  = make_prior(nearest[1:8]),
               matched_5  = make_prior(nearest[1:5]),
               matched_12 = make_prior(nearest[1:12]),
               vague      = list(mu0 = 0, tau0 = 100, tau_bar = 50))

fit_bgam <- function(p) {
  brm(bf(mmr | se(obs_se, sigma = TRUE) ~ s(year, bs = "tp", k = 10)),
      data = d_mmr, family = gaussian(),
      prior = c(prior_string(sprintf("student_t(3, %.1f, %.1f)", p$mu0, p$tau0), class = "Intercept"),
                prior(normal(0, 20), class = sds),
                prior_string(sprintf("student_t(3, 0, %.1f)", p$tau_bar), class = "sigma")),
      chains = 4, cores = 4, iter = 2000, warmup = 1000, refresh = 0, silent = 2,
      seed = 44, control = list(adapt_delta = 0.99, max_treedepth = 12))
}
fits  <- lapply(priors, fit_bgam)
draws <- lapply(fits, function(f) fitted(f, summary = FALSE))
mmr_summary <- function(dr) tibble(year = d_mmr$year, mmr = colMeans(dr),
                                   mmr_lo = apply(dr, 2, quantile, 0.1),
                                   mmr_hi = apply(dr, 2, quantile, 0.9))

diagnostics <- c(divergent = sum(nuts_params(fits$main, pars = "divergent__")$Value),
                 rhat_max  = max(rhat(fits$main), na.rm = TRUE))
prob_up <- mean(draws$main[, d_mmr$year == 2023] > draws$main[, d_mmr$year == 2008])

# Empowerment and labor --------------------------------------------------------
# Education: the table has no level below ISCED 2, so the share is 100 by construction
d_se <- tibble(year = years, se_f = 100, se_m = 100)

d_pr <- read.csv("greenland-parliament-annual.csv") %>%
  transmute(year, seats_f, pr_f = 100 * seats_f / seats, pr_m = 100 * seats_m / seats)

# Employment: link the old series (2008-2020) to the new level using the 2016-2020 overlap
d_lab_old <- read.csv("ARXBFB5_old_20261209-004249.csv") %>%
  transmute(year = time + 2008, sex = if_else(gender == 1, "M", "F"), X)
d_lab_new <- read.csv("ARXBFB05_20261209-004249.csv") %>%
  transmute(year = aar, sex = if_else(sex == "M", "M", "F"), X)
d_link <- inner_join(d_lab_old, d_lab_new, by = c("year", "sex"), suffix = c("_old", "_new")) %>%
  group_by(sex) %>% summarise(factor = mean(X_new / X_old))
d_lab <- bind_rows(filter(d_lab_old, year < 2016) %>% left_join(d_link, by = "sex") %>%
                     transmute(year, sex, X = X * factor),
                   d_lab_new) %>%
  pivot_wider(names_from = sex, values_from = X) %>% rename(lfpr_m = M, lfpr_f = F)

# GII (UNDP 2025 Technical Notes) ----------------------------------------------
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
  tibble(gii = 1 - harm / (health * empowerment * labor)^(1/3), health, empowerment, labor)
}
gii_at <- function(x, m) calc_gii(m, x$abr, x$pr_f, x$pr_m, x$se_f, x$se_m, x$lfpr_f, x$lfpr_m)

# Validation against UNDP's published 2022 values for all countries
d_val <- read_excel("hdr-data.xlsx") %>% filter(as.numeric(year) == 2022) %>%
  mutate(value = as.numeric(value)) %>% select(country, indicatorCode, value) %>%
  pivot_wider(names_from = indicatorCode, values_from = value) %>%
  drop_na(gii, mmr, abr, pr_f, pr_m, se_f, se_m, lfpr_f, lfpr_m)
dev_2022   <- abs(d_val$gii - gii_at(d_val, d_val$mmr)$gii)
validation <- c(n = nrow(d_val), mad = mean(dev_2022), max = max(dev_2022))

# Greenland, 2008-2023
d <- d_abr %>%
  inner_join(mmr_summary(draws$main), by = "year") %>%
  inner_join(d_se, by = "year") %>% inner_join(d_pr, by = "year") %>%
  inner_join(d_lab, by = "year") %>% filter(year %in% years)
lo <- gii_at(d, d$mmr_lo); hi <- gii_at(d, d$mmr_hi)
d <- bind_cols(d, gii_at(d, d$mmr)) %>%
  mutate(gii_lo = pmin(lo$gii, hi$gii), gii_hi = pmax(lo$gii, hi$gii),
         health_lo = pmin(lo$health, hi$health), health_hi = pmax(lo$health, hi$health))

d23 <- filter(d, year == 2023)
counterfactual <- gii_at(d23, d$mmr[d$year == 2008])   # 2023 with the 2008 MMR

# Bound on the indicator substitutions: 2023 GII with complete parity in
# employment and parliamentary seats (the index is invariant to rescaling
# both sexes' values by a common factor, so only the female/male ratio matters)
parity_2023 <- gii_at(mutate(d23, lfpr_f = lfpr_m, pr_f = 50, pr_m = 50), d23$mmr)$gii

# Comparators (UNDP published values) ------------------------------------------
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
validation_comparators <- c(n = sum(!is.na(dev_comp)), mad = mean(dev_comp, na.rm = TRUE),
                            max = max(dev_comp, na.rm = TRUE))

ranking <- bind_rows(transmute(d, country = "Greenland", year, gii),
                     select(hdr, country, year, gii)) %>%
  group_by(year) %>% summarise(highest = country[which.max(gii)])

next_highest_2023 <- max(hdr$gii[hdr$year == 2023], na.rm = TRUE)
mmr_threshold <- if (gii_at(d23, 10)$gii > next_highest_2023) NA else
  uniroot(function(m) gii_at(d23, m)$gii - next_highest_2023, c(10, 1000))$root

sensitivity <- imap_dfr(draws, function(dr, nm) {
  s <- filter(mmr_summary(dr), year == 2023)
  tibble(prior = nm, mmr = s$mmr, mmr_lo = s$mmr_lo, mmr_hi = s$mmr_hi,
         gii = gii_at(d23, s$mmr)$gii)
})

# Figure 1 ---------------------------------------------------------------------
colors <- setNames(c(scales::hue_pal()(8), "darkblue"), c(comparators, "Greenland"))
labels <- bind_rows(filter(hdr, year == 2008) %>% select(country, year, gii),
                    filter(d, year == 2008) %>% transmute(country = "Greenland", year, gii))
fig1a <- ggplot() +
  geom_line(data = hdr, aes(year, gii, color = country), linewidth = 0.8) +
  geom_ribbon(data = d, aes(year, ymin = gii_lo, ymax = gii_hi), fill = "darkblue", alpha = 0.15) +
  geom_line(data = d, aes(year, gii), color = "darkblue", linewidth = 1.2) +
  geom_text_repel(data = labels, aes(year, gii, label = country, color = country),
                  hjust = 1.1, size = 3, direction = "y", nudge_x = -0.5,
                  segment.size = 0.3, segment.color = "grey50") +
  scale_color_manual(values = colors) +
  scale_x_continuous(expand = expansion(mult = c(0.15, 0.05))) +
  labs(title = "A. Gender Inequality Index", x = "Year", y = "GII") + theme_minimal() +
  theme(legend.position = "none", plot.title = element_text(face = "bold", size = 10))

# Component indicators in 2008 and 2023 for panels B-F
d_fig <- bind_rows(mutate(d, country = "Greenland"), hdr) %>%
  filter(year %in% c(2008, 2023)) %>%
  transmute(country, year = factor(year), mmr_lo, mmr_hi,
            `B. Maternal mortality ratio` = mmr, `C. Adolescent birth rate` = abr,
            `D. Women in parliament (%)` = pr_f, `E. Education (F/M ratio)` = se_f / se_m,
            `F. Labor market (F/M ratio)` = lfpr_f / lfpr_m) %>%
  pivot_longer(-c(country, year, mmr_lo, mmr_hi), names_to = "indicator") %>%
  mutate(country = factor(country, levels = rev(c("Greenland", sort(comparators)))),
         lo = if_else(indicator == "B. Maternal mortality ratio", mmr_lo, NA_real_),
         hi = if_else(indicator == "B. Maternal mortality ratio", mmr_hi, NA_real_))

# Common scale for the two ratio panels
d_limits <- tibble(indicator = rep(c("E. Education (F/M ratio)", "F. Labor market (F/M ratio)"), each = 2),
                   value = rep(c(0.75, 1.05), 2))

# Panels B-F: component indicators by country
fig1b <- ggplot(d_fig, aes(value, country, color = country)) +
  geom_blank(data = d_limits, aes(x = value), inherit.aes = FALSE) +
  geom_line(aes(group = country), linewidth = 0.6) +
  geom_errorbar(data = filter(d_fig, !is.na(lo), year == "2008"), aes(xmin = lo, xmax = hi),
                width = 0.3, orientation = "y", position = position_nudge(y = 0.25)) +
  geom_errorbar(data = filter(d_fig, !is.na(lo), year == "2023"), aes(xmin = lo, xmax = hi),
                width = 0.3, orientation = "y", position = position_nudge(y = -0.25)) +
  geom_point(aes(shape = year), size = 2, fill = "white", stroke = 0.8) +
  scale_shape_manual(values = c("2008" = 21, "2023" = 16), name = NULL) +
  scale_color_manual(values = colors, guide = "none") +
  scale_x_continuous(breaks = scales::breaks_pretty(n = 3)) +
  facet_wrap(~indicator, nrow = 1, scales = "free_x", labeller = label_wrap_gen(width = 16)) +
  labs(x = NULL, y = NULL) + theme_minimal(base_size = 9) +
  theme(legend.position = "bottom", strip.text = element_text(hjust = 0, face = "bold"))

# Combine the panels and save
fig1 <- fig1a / fig1b + plot_layout(heights = c(2, 1))
ggsave("fig1.pdf", fig1, width = 210, height = 210, units = "mm")

# Values reported in the paper -------------------------------------------------
tertiary_2023 <- read.csv("UDXISCPROH_20260519-114256.csv") %>%
  filter(ISCED11_level_grp == 3, Aar == 2023) %>% group_by(Sex) %>% summarise(X = sum(X))

table2 <- bind_rows(mutate(d, country = "Greenland"), hdr) %>%
  filter(year %in% c(2008, 2023)) %>%
  transmute(country, year, mmr = round(mmr), abr = round(abr), pr_f = round(pr_f, 1),
            se_ratio = round(se_f / se_m, 2), lfpr_ratio = round(lfpr_f / lfpr_m, 2)) %>%
  pivot_wider(names_from = year, values_from = c(mmr, abr, pr_f, se_ratio, lfpr_ratio)) %>%
  as.data.frame()

list(registered     = c(deaths = sum(d_mmr$deaths), births = sum(d_mmr$births),
                        first = min(d_mmr$year), last = max(d_mmr$year)),
     employment_link = d_link,
     priors         = priors,
     diagnostics    = diagnostics,
     validation     = validation,
     validation_comparators = validation_comparators,
     greenland      = d,
     table2         = table2,
     ranking        = ranking,
     comparators    = filter(hdr, year %in% c(2008, 2023)) %>% select(country, year, gii, mmr, abr),
     counterfactual = counterfactual,
     parity_2023    = parity_2023,
     prob_mmr_up    = prob_up,
     sensitivity    = sensitivity,
     mmr_threshold  = mmr_threshold,
     tertiary_2023  = tertiary_2023)
print(select(filter(d, year %in% c(2008, 2023)), year, gii, gii_lo, gii_hi, lfpr_f, lfpr_m))
sessionInfo()