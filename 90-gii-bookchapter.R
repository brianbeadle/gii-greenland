################################################################################
# Project: GII estimates for Greenland over time
# Author: Beadle
# Last updated: 18.05.26
################################################################################

# Clear environment and load packages
rm(list = ls())
library(haven)
library(tictoc)
library(dplyr)
library(tidyr)
library(tidyverse)
library(readxl)
library(purrr)
library(caret)
library(kableExtra)
library(mgcv)
library(patchwork)
library(ggrepel)
library(brms)
library(cmdstanr)
library(posterior)
options(brms.backend = "cmdstanr")

# Set working drive
setwd("C:/Users/brbe/Documents/GitHub/gii-greenland")

################################################################################
# Indicator estimations, health dimension
################################################################################

# Pregnancy-related deaths and live births per year (data set from other paper)
d_birthsdeaths <- read.csv("greenland-births-deaths.csv")

# Adolescent birth rate (Teen births per 1,000 pop, age 15-19)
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

# MMR estimation (Bayesian GAM, replicating methods from companion paper)
# Derive informative priors from WHO high-income panel
hi_trends <- read.csv("AC597B1_ALL_LATEST.csv") %>%
  mutate(year = as.numeric(DIM_TIME), mmr = as.numeric(RATE_PER_100000_N),
         country = GEO_NAME_SHORT) %>%
  select(year, country, mmr) %>%
  filter(country %in% c(
    "Andorra","Antigua and Barbuda","Australia","Austria","Bahamas",
    "Bahrain","Barbados","Belgium","Brunei Darussalam","Canada",
    "Chile","Croatia","Cyprus","Czechia","Denmark","Estonia",
    "Finland","France","Germany","Greece","Hungary","Iceland",
    "Ireland","Israel","Italy","Japan","Republic of Korea","Kuwait",
    "Latvia","Lithuania","Luxembourg","Malta","Monaco",
    "Netherlands (Kingdom of the)","New Zealand","Norway","Oman",
    "Poland","Portugal","Puerto Rico","Qatar","Romania",
    "San Marino","Saudi Arabia","Seychelles","Singapore",
    "Slovakia","Slovenia","Spain","Sweden","Switzerland",
    "Trinidad and Tobago","United Arab Emirates",
    "United Kingdom of Great Britain and Northern Ireland",
    "United States of America","Uruguay",
    "Bulgaria","Costa Rica","Panama","Guyana","Palau","Nauru"
  ), !is.na(mmr)) %>%
  group_by(country) %>%
  filter(n() >= 20) %>%
  summarise(mean_mmr = mean(mmr), sd_mmr = sd(mmr), .groups = "drop")

prior_mean_mmr <- mean(hi_trends$mean_mmr, na.rm = TRUE)
prior_sd_mmr   <- mean(hi_trends$sd_mmr,   na.rm = TRUE)

rm(hi_trends)

# Fit Bayesian GAM
fit_mmr <- brm(
  formula = bf(mmr | se(obs_se, sigma = TRUE) ~ s(year, bs = "tp", k = 10)),
  data    = d_birthsdeaths %>%
    mutate(
      mmr    = (deaths / births) * 100000,
      obs_se = 100000 * sqrt(deaths + 3/8) / births
    ),
  family  = gaussian(),
  prior   = c(
    prior_string(paste0("student_t(3, ", round(prior_mean_mmr, 1), ", ",
                        round(prior_sd_mmr, 1), ")"), class = "Intercept"),
    prior(normal(0, 20), class = sds),
    prior_string(paste0("student_t(3, 0, ",
                        round(prior_sd_mmr, 1), ")"), class = "sigma")
  ),
  chains  = 4, cores = 4,
  iter    = 2000, warmup = 1000,
  refresh = 0, silent = 2,
  control = list(adapt_delta = 0.95)
)

cat("Max Rhat:", max(rhat(fit_mmr), na.rm = TRUE), "\n")
cat("Min neff ratio:", min(neff_ratio(fit_mmr), na.rm = TRUE), "\n")

d_health <- d_health %>%
  left_join(
    fitted(fit_mmr, probs = c(0.10, 0.90)) %>%
      as_tibble() %>%
      bind_cols(d_birthsdeaths %>% select(year)) %>%
      rename(mmr = Estimate, mmr_lo80 = Q10, mmr_hi80 = Q90) %>%
      select(year, mmr, mmr_lo80, mmr_hi80),
    by = "year"
  ) %>%
  filter(year > 2007, year < 2024)

rm(d_birthsdeaths, fit_mmr, prior_mean_mmr, prior_sd_mmr)

################################################################################
# Indicator estimations, empowerment dimension
################################################################################

# Share of female/male with at least ISCED 2
d_gradrate <- read.csv("UDXISCPROH_20260519-114256.csv") %>%
  group_by(Sex, Aar) %>%
  summarise(X = sum(X), .groups = "drop") %>%
  pivot_wider(names_from = Sex, values_from = X) %>%
  rename(year = Aar, se_m = M, se_f = K) %>%
  arrange(year)

# Share of female/male in parliament
d_parliament <- data.frame(
  year = 2002:2023,
  pr_f = c(25.8, 25.8, 25.8, 35.7, 35.7, 35.7, 35.7, 29.2, 29.2, 29.2, 29.2, 
            35.5, 33.3, 33.3, 30.2, 31.0, 31.6, 31.6, 32.1, 32.1, 29.0, 29.0),
  pr_m = c(74.2, 74.2, 74.2, 64.3, 64.3, 64.3, 64.3, 70.8, 70.8, 70.8, 70.8, 
            64.5, 66.7, 66.7, 69.8, 69.0, 68.4, 68.4, 67.9, 67.9, 71.0, 71.0)
)

d_empowerment <- d_gradrate %>%
  left_join(d_parliament, by = "year") %>%
  filter(year > 2007, year < 2024)

rm(d_gradrate, d_parliament)

################################################################################
# Indicator dimensions, labor market dimension
################################################################################

# Employment rate, men and women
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
# GII estimations, cross-sectional validation of aggregation methods
################################################################################

d_gii <- d_health %>%
  left_join(d_empowerment, by = "year") %>%
  left_join(d_labor, by = "year")

rm(d_health, d_empowerment, d_labor)

d_2022 <- d_gii %>%
  filter(year == 2022) %>%
  transmute(
    country = "Greenland",
    mmr     = ifelse(mmr < 10, 10, mmr),
    abr     = abr,
    se_f    = se_f / 100,
    se_m    = se_m / 100,
    pr_f    = pr_f / 100,
    pr_m    = pr_m / 100,
    lfpr_f  = lfpr_f / 100,
    lfpr_m  = lfpr_m / 100,
    gii     = 0
  )

d_un <- read_excel("raw/hdr-data-all-2022.xlsx") %>%
  select(-countryIsoCode, -indexCode, -index, -dimension,
         -note, -indicator, -year) %>%
  pivot_wider(names_from = indicatorCode, values_from = value) %>%
  mutate(
    lfpr_f = lfpr_f / 100,
    lfpr_m = lfpr_m / 100,
    se_f   = se_f   / 100,
    se_m   = se_m   / 100,
    pr_f   = pr_f   / 100,
    pr_m   = pr_m   / 100,
    mmr    = ifelse(mmr < 10, 10, mmr),
    year   = 2022
  ) %>%
  bind_rows(d_2022) %>%
  arrange(country)

d_un <- d_un %>%
  mutate(
    mmr         = ifelse(mmr < 10, 10, mmr),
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

ggplot(d_un, aes(x = gii, y = gii2, color = country)) +
  geom_point(data = subset(d_un, country != "Greenland"),
             size = 4, shape = 21, color = "black") +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "red") +
  labs(title = "Comparison of GII and GII2 (2022 cross-section)",
       x = "Original GII", y = "Calculated GII2") +
  theme_minimal() +
  theme(legend.position = "none")

rm(d_un, d_2022)

################################################################################
# GII estimations, time series for Greenland
################################################################################

calc_gii <- function(mmr, abr, pr_f, pr_m, se_f, se_m, lfpr_f, lfpr_m) {
  mmr    <- ifelse(mmr < 10, 10, mmr)
  pr_f   <- pr_f   / 100
  pr_m   <- pr_m   / 100
  se_f   <- se_f   / 100
  se_m   <- se_m   / 100
  lfpr_f <- lfpr_f / 100
  lfpr_m <- lfpr_m / 100
  health      <- (sqrt((10 / mmr) * (1 / abr)) + 1) / 2
  empowerment <- (sqrt(pr_f * se_f) + sqrt(pr_m * se_m)) / 2
  labor       <- (lfpr_f + lfpr_m) / 2
  female      <- (sqrt((10 / mmr) * (1 / abr)) * sqrt(pr_f * se_f) * lfpr_f)^(1/3)
  male        <- (1 * sqrt(pr_m * se_m) * lfpr_m)^(1/3)
  harmean     <- ((1/2) * ((1/female) + (1/male)))^(-1)
  dims        <- (health * empowerment * labor)^(1/3)
  tibble(
    gii         = 1 - (harmean / dims),
    health      = health,
    empowerment = empowerment,
    labor       = labor
  )
}

central <- calc_gii(d_gii$mmr,      d_gii$abr, d_gii$pr_f, d_gii$pr_m,
                    d_gii$se_f, d_gii$se_m, d_gii$lfpr_f, d_gii$lfpr_m)
lo      <- calc_gii(d_gii$mmr_hi80, d_gii$abr, d_gii$pr_f, d_gii$pr_m,
                    d_gii$se_f, d_gii$se_m, d_gii$lfpr_f, d_gii$lfpr_m)
hi      <- calc_gii(d_gii$mmr_lo80, d_gii$abr, d_gii$pr_f, d_gii$pr_m,
                    d_gii$se_f, d_gii$se_m, d_gii$lfpr_f, d_gii$lfpr_m)

bind_rows(
  d_gii %>% transmute(country = "Greenland", year, value = gii,
                      lo = gii_lo, hi = gii_hi),
  hdr_data %>% filter(country %in% label_countries) %>%
    rename(value = gii)
) %>%
  mutate(across(where(is.numeric), ~ round(., 3))) %>%
  arrange(year, country) %>%
  print(n = Inf)

rm(central, lo, hi)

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
# Main GII plot
################################################################################

hdr_data <- read_excel("raw/hdr-data.xlsx") %>%
  filter(indicatorCode == "gii", year >= 2008, year <= 2023) %>%
  mutate(year = as.numeric(year), gii = as.numeric(value)) %>%
  select(country, year, gii)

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
  labs(
    title    = "Gender Inequality Index, circumpolar north countries (2008-2023)",
    subtitle = "Shaded band reflects 80% credible interval from Bayesian MMR estimate",
    x        = "Year", y = "GII"
  ) +
  theme_minimal() +
  theme(legend.position = "none")

ggsave("fig1.pdf", plot = plot_gii, width = 7, height = 4, units = "in")

d_gii %>%
  select(year, gii, gii_lo, gii_hi) %>%
  mutate(across(where(is.numeric), ~ round(., 3))) %>%
  print(n = Inf)

################################################################################
# Dimension indices for comparator countries (all years)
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
    across(c(pr_f, pr_m, se_f, se_m), ~ . / 100),
    across(c(lfpr_f, lfpr_m),         ~ . / 100),
    mmr         = ifelse(mmr < 10, 10, mmr),
    health      = (sqrt((10 / mmr) * (1 / abr)) + 1) / 2,
    empowerment = (sqrt(pr_f * se_f) + sqrt(pr_m * se_m)) / 2,
    labor       = (lfpr_f + lfpr_m) / 2
  ) %>%
  select(country, year, health, empowerment, labor)

################################################################################
# Dimension plots
################################################################################

plot_dimension <- function(dim_col, title, ribbon = FALSE) {
  ggplot() +
    
    geom_line(
      data = hdr_dims,
      aes(year, .data[[dim_col]], group = country, color = country),
      linewidth = 0.8, alpha = 0.7
    ) +
    
    {if (ribbon)
      geom_ribbon(
        data = d_gii,
        aes(x = year,
            ymin = .data[[paste0(dim_col, "_lo")]],
            ymax = .data[[paste0(dim_col, "_hi")]]),
        fill = "darkblue", alpha = 0.15,
        inherit.aes = FALSE
      )
    } +
    
    geom_line(
      data = d_gii,
      aes(year, .data[[dim_col]]),
      color = "darkblue", linewidth = 1.2
    ) +
    
    geom_text_repel(
      data = bind_rows(
        hdr_dims %>% group_by(country) %>% filter(year == min(year)),
        d_gii %>% filter(year == min(year)) %>%
          transmute(country = "Greenland", year,
                    health, empowerment, labor)
      ),
      aes(year, .data[[dim_col]], label = country, color = country),
      hjust         = 1.1,
      size          = 3,
      direction     = "y",
      nudge_x       = -0.5,
      segment.size  = 0.3,
      segment.color = "grey50",
      box.padding   = 0.3,
      show.legend   = FALSE
    ) +
    
    scale_color_manual(values = country_colors) +
    scale_x_continuous(expand = expansion(mult = c(0.15, 0.05))) +
    
    labs(
      title   = title,
      x       = "Year",
      y       = "Index (0-1)",
      caption = if (ribbon) "Shaded band reflects 80% credible interval from Bayesian MMR estimate" else NULL
    ) +
    theme_minimal() +
    theme(legend.position = "none")
}

dim_tables <- list(
  fig2 = list(col = "health",      lo = "health_lo",  hi = "health_hi"),
  fig3 = list(col = "empowerment", lo = NULL,         hi = NULL),
  fig4 = list(col = "labor",       lo = NULL,         hi = NULL)
)

plots <- list(
  fig2 = plot_dimension("health",      
                        "Health dimension index",        
                        ribbon = TRUE),
  fig3 = plot_dimension("empowerment", 
                        "Empowerment dimension index",   
                        ribbon = FALSE),
  fig4 = plot_dimension("labor",       
                        "Labour market dimension index", 
                        ribbon = FALSE)
)

for (name in names(plots)) {
  
  ggsave(
    filename = paste0(name, ".pdf"),
    plot     = plots[[name]],
    width    = 7, height = 4, units = "in"
  )
  
  dim_col   <- dim_tables[[name]]$col
  lo_col    <- dim_tables[[name]]$lo
  hi_col    <- dim_tables[[name]]$hi
  plot_name <- switch(name,
                      fig2 = "Health dimension index",
                      fig3 = "Empowerment dimension index",
                      fig4 = "Labour market dimension index")
  
  gl_tab <- d_gii %>%
    transmute(country = "Greenland", year,
              value = .data[[dim_col]],
              lo    = if (!is.null(lo_col)) .data[[lo_col]] else NA_real_,
              hi    = if (!is.null(hi_col)) .data[[hi_col]] else NA_real_)
  
  comp_tab <- hdr_dims %>%
    transmute(country, year, value = .data[[dim_col]])
  
  cat("\n---", name, ":", plot_name, "---\n")
  bind_rows(gl_tab, comp_tab) %>%
    mutate(across(where(is.numeric), ~ round(., 3))) %>%
    arrange(year, country) %>%
    print(n = Inf)
}

################################################################################
# Tertiary education in Greenland
################################################################################

d_tertiary <- read.csv("UDXISCPROH_20260603-142430.csv")

d_tertiary <- read.csv("UDXISCPROH_20260603-142430.csv") %>%
  filter(ISCED11_level_grp == 3) %>%
  group_by(Sex, Aar) %>%
  summarise(value = sum(X), .groups = "drop") %>%
  rename(year = Aar) %>%
  mutate(sex = if_else(Sex == "M", "Male", "Female")) %>%
  select(year, sex, value)

plot_tertiary <- ggplot(d_tertiary, aes(year, value, color = sex)) +
  geom_line(linewidth = 1.2) +
  geom_text_repel(
    data = d_tertiary %>% group_by(sex) %>% filter(year == min(year)),
    aes(label = sex),
    hjust         = 1.1,
    size          = 3,
    direction     = "y",
    nudge_x       = -0.5,
    segment.size  = 0.3,
    segment.color = "grey50",
    box.padding   = 0.3,
    show.legend   = FALSE
  ) +
  scale_color_manual(values = c("Female" = "darkblue", "Male" = "coral")) +
  scale_x_continuous(expand = expansion(mult = c(0.15, 0.05))) +
  labs(
    title = "Tertiary education (ISCED 5-8), Greenland",
    x     = "Year",
    y     = "%"
  ) +
  theme_minimal() +
  theme(legend.position = "none")

ggsave("fig5.pdf", plot = plot_tertiary, width = 7, height = 4, units = "in")

d_tertiary %>%
  pivot_wider(names_from = sex, values_from = value) %>%
  mutate(gap = Female - Male) %>%
  print(n = Inf)
