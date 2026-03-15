################################################################################
# SMOOTHING METHODS COMPARISON FOR SMALL-POPULATION MMR ESTIMATION
# Application: Gender Inequality Index Construction
################################################################################

rm(list = ls())
library(readxl)
library(dplyr)
library(tidyverse)
library(zoo)
library(mgcv)
library(mFilter)
library(forecast)
library(brms)
library(future)
library(furrr)
library(patchwork)

setwd("C:/Users/beadl/Documents/Github/gii-greenland")

d <- read_excel("hdr-data.xlsx") %>%
  select(country, year, indicatorCode, value) %>%
  filter(indicatorCode == "mmr") %>%
  mutate(year = as.numeric(year), value = as.numeric(value))

high_income_countries <- c(
  "Andorra","Antigua and Barbuda","Aruba","Australia","Austria","Bahamas",
  "Bahrain","Barbados","Belgium","Bermuda","Brunei Darussalam","Canada",
  "Cayman Islands","Channel Islands","Chile","Croatia","Cyprus","Czechia",
  "Denmark","Estonia","Faroe Islands","Finland","France","Germany","Greece",
  "Greenland","Hong Kong SAR, China","Hungary","Iceland","Ireland","Israel",
  "Italy","Japan","Korea (Republic of)","Kuwait","Latvia","Liechtenstein",
  "Lithuania","Luxembourg","Macao SAR, China","Malta","Monaco","Netherlands",
  "New Zealand","Norway","Oman","Poland","Portugal","Puerto Rico","Qatar",
  "San Marino","Saudi Arabia","Seychelles","Singapore","Slovakia","Slovenia",
  "Spain","Sweden","Switzerland","Trinidad and Tobago","United Arab Emirates",
  "United Kingdom","United States","Uruguay"
)

mmr_high_income <- d %>%
  filter(country %in% high_income_countries) %>%
  group_by(year) %>%
  summarise(mean_mmr = mean(value, na.rm = TRUE))

mmr_country_trends <- d %>%
  filter(country %in% high_income_countries, !is.na(value)) %>%
  group_by(country) %>%
  filter(n() >= 20) %>%
  summarise(
    n_years     = n(),
    start_mmr   = first(value),
    end_mmr     = last(value),
    mean_mmr    = mean(value),
    sd_mmr      = sd(value),
    trend_coef  = coef(lm(value ~ year))[2],
    trend_pval  = summary(lm(value ~ year))$coefficients[2, 4],
    volatility  = sd(diff(value)),
    max_jump    = max(abs(diff(value))),
    ar1_coef    = cor(value[-n()], value[-1]),
    .groups     = "drop"
  ) %>%
  mutate(
    trend_type    = case_when(
      trend_coef < -0.2 & trend_pval < 0.05 ~ "Declining",
      abs(trend_coef) <= 0.2 | trend_pval >= 0.05 ~ "Flat",
      TRUE ~ "Other"
    ),
    has_shocks    = max_jump > (2 * volatility),
    high_autocorr = ar1_coef > 0.6
  )

trend_summary <- mmr_country_trends %>%
  summarise(
    total_countries = n(),
    declining       = sum(trend_type == "Declining"),
    flat            = sum(trend_type == "Flat"),
    with_shocks     = sum(has_shocks, na.rm = TRUE),
    high_autocorr   = sum(high_autocorr, na.rm = TRUE),
    across(c(declining, flat, with_shocks, high_autocorr),
           ~ round(100 * . / total_countries, 1),
           .names = "{.col}_pct")
  )

# MMR trend classification summaries
print(trend_summary)
print(mmr_country_trends %>%
        select(country, trend_type, has_shocks, high_autocorr, trend_coef) %>%
        arrange(trend_type, desc(abs(trend_coef))), n = 51)

# Cleaning up
rm(trend_summary)

################################################################################
# FIGURE: COUNTRY TRENDS + MEAN
################################################################################

all_ts <- d %>%
  filter(country %in% high_income_countries, !is.na(value)) %>%
  left_join(mmr_country_trends %>% select(country, trend_type), by = "country") %>%
  select(country, year, value, trend_type) %>%
  bind_rows(
    mmr_high_income %>%
      transmute(country = "_mean", year, value = mean_mmr, 
                trend_type = "Mean")
  ) %>%
  mutate(trend_type = factor(trend_type,
                             levels = c("Declining", "Flat", "Other", 
                                        "Mean")))
fig_country_trends <- ggplot(all_ts,
                             aes(year, value, group = country, color = trend_type,
                                 linewidth = trend_type, alpha = trend_type)) +
  geom_line(lineend = "round") +
  scale_color_manual(values = c("Declining" = "#2166ac", "Flat" = "#f4a582",
                                "Other" = "#999999", "Mean" = "black"),
                     name = NULL) +
  scale_linewidth_manual(values = c(0.35, 0.35, 0.35, 1.4), guide = "none") +
  scale_alpha_manual(values = c(0.35, 0.35, 0.35, 1),       guide = "none") +
  guides(color = guide_legend(override.aes = list(linewidth = 1.1, alpha = 1))) +
  labs(
    title    = "Maternal mortality trends, high-income countries (1990–2023)",
    subtitle = "Individual country trajectories colored by trend classification; bold line = unweighted mean",
    x = "Year", y = "MMR (per 100,000 births)",
    caption  = "n = 51 countries with ≥20 years of data. Declining: β < −0.2, p < 0.05."
  ) +
  theme_minimal(base_size = 11) +
  theme(
    plot.title             = element_text(face = "bold", size = 12),
    plot.subtitle          = element_text(size = 9, color = "grey40"),
    plot.caption           = element_text(size = 8, color = "grey50"),
    legend.position        = "inside",
    legend.position.inside = c(0.88, 0.75),
    legend.background      = element_rect(fill = alpha("white", 0.85), color = NA),
    legend.key.width       = unit(1.2, "cm"),
    legend.text            = element_text(size = 9),
    panel.grid.minor       = element_blank()
  )

print(fig_country_trends)
ggsave("fig1.pdf", 
       fig_country_trends, 
       width = 8, height = 5.5, units = "in")

# Cleaning up
rm(all_ts, fig_country_trends, mmr_country_trends)

################################################################################
# 1. GENERATE SIMULATION DATA
################################################################################

set.seed(42)
years <- 1990:2023
n_years <- length(years)

# Use actual high-income country MMR trajectory
high_income_mmr <- mmr_high_income$mean_mmr

# Single realistic scenario: declining trend matching high-income countries
true_mmr_realistic <- high_income_mmr

# Simulation function
simulate_mmr <- function(true_mmr, births, sim_id) {
  lambda <- (true_mmr / 100000) * births
  deaths <- rpois(n_years, lambda = lambda)
  observed_mmr <- (deaths / births) * 100000
  obs_se <- 100000 * sqrt(true_mmr / (100000 * births))
  tibble(
    sim_id = sim_id,
    year = years,
    true_mmr = true_mmr,
    observed_mmr = observed_mmr,
    obs_se = obs_se,
    deaths = deaths
  )
}

# Generate simulations - only n=800 (Greenland scale)
sim_data_all <- tibble(sim_id = 1:1000) %>%
  rowwise() %>%
  mutate(
    data = list(simulate_mmr(true_mmr_realistic, births = 800, sim_id))
  ) %>%
  ungroup() %>%
  select(data) %>%
  unnest(data)

################################################################################
# 2. APPLY CLASSICAL SMOOTHING METHODS
################################################################################

smooth_ma <- function(x, window) {
  rollmean(x, k = window, fill = NA, align = "center")
}

smooth_exp <- function(x) {
  fit <- ets(ts(x), model = "AAN")
  fitted(fit)
}

smooth_hp <- function(x) {
  hp_result <- hpfilter(x, freq = 6.25)
  hp_result$trend
}

smooth_gam <- function(x, year) {
  data_temp <- tibble(mmr = x, year = year)
  tryCatch({
    fit <- gam(mmr ~ s(year, k = 10), data = data_temp, method = "REML")
    fitted(fit)
  }, error = function(e) rep(NA_real_, length(x)))
}

smooth_loess <- function(x, year) {
  fit <- loess(x ~ year, span = 0.5)
  fitted(fit)
}

all_results <- sim_data_all %>%
  group_by(sim_id) %>%
  mutate(
    mmr_raw = observed_mmr,
    mmr_ma3 = smooth_ma(observed_mmr, 3),
    mmr_ma5 = smooth_ma(observed_mmr, 5),
    mmr_exp = smooth_exp(observed_mmr),
    mmr_hp = smooth_hp(observed_mmr),
    mmr_gam = smooth_gam(observed_mmr, year),
    mmr_loess = smooth_loess(observed_mmr, year)
  ) %>%
  ungroup()

################################################################################
# 3. APPLY BAYESIAN GAM (with saving/loading)
################################################################################

formula <- bf(mmr | se(obs_se, sigma = TRUE) ~ s(year, bs = "tp", k = 12))

bayesian_file <- "04-bayesian_gam_fits.rds"

if (file.exists(bayesian_file)) {
  cat("\n=== LOADING SAVED BAYESIAN GAM RESULTS ===\n")
  all_results <- readRDS(bayesian_file)
  cat("Loaded successfully!\n")
  
} else {
  cat("\n=== FITTING BAYESIAN GAM ===\n")
  cat("Setting up parallel processing...\n")
  
  # Set up parallel processing - 10 datasets, use all available workers
  plan(multisession, workers = 10)
  
  smooth_bayesian_gam <- function(x, year, se) {
    
    data_temp <- tibble(
      mmr = x,
      year = year,
      obs_se = se
    )
    
    tryCatch({
      fit <- brm(
        formula = formula,
        data = data_temp,
        family = gaussian(),
        prior = c(
          prior(student_t(3, 20, 5.7), class = Intercept), 
          prior(normal(0, 20), class = sds),
          prior(student_t(3, 0, 5.7), class = sigma)
        ),
        chains = 2,
        iter = 1000,
        warmup = 500,
        cores = 1,
        refresh = 0,
        silent = 2
      )
      
      fitted(fit)[, "Estimate"]
      
    }, error = function(e) {
      rep(NA_real_, length(x))
    })
  }
  
  bayesian_results <- all_results %>%
    group_by(sim_id) %>%
    nest() %>%
    mutate(
      bayes_gam = future_map(data, ~{
        smooth_bayesian_gam(.x$observed_mmr, .x$year, .x$obs_se)
      }, .options = furrr_options(seed = TRUE))
    ) %>%
    unnest(c(data, bayes_gam)) %>%
    rename(mmr_bayes_gam = bayes_gam)
  
  # Clean up parallel workers
  plan(sequential)
  
  all_results <- all_results %>%
    left_join(
      bayesian_results %>% select(sim_id, year, mmr_bayes_gam),
      by = c("sim_id", "year")
    )
  
  saveRDS(all_results, bayesian_file)
  cat("\nBayesian results saved to", bayesian_file, "\n")
}

################################################################################
# 4. CALCULATE PERFORMANCE METRICS
################################################################################

calc_volatility <- function(x) {
  sd(diff(x), na.rm = TRUE)
}

calc_trend <- function(mmr, year) {
  if(all(is.na(mmr))) return(NA)
  coef(lm(mmr ~ year, na.action = na.exclude))[2]
}

calc_max_jump <- function(x) {
  d <- abs(diff(x))
  if (all(is.na(d))) return(NA_real_)
  max(d, na.rm = TRUE)
}

metrics <- all_results %>%
  group_by(sim_id) %>%
  summarise(
    across(starts_with("mmr_"), 
           list(
             volatility = ~calc_volatility(.x),
             max_jump = ~calc_max_jump(.x),
             mape = ~mean(abs((.x - true_mmr) / true_mmr), na.rm = TRUE) * 100,
             mae = ~median(abs(.x - true_mmr), na.rm = TRUE),
             trend_error = ~abs(calc_trend(.x, year) - calc_trend(true_mmr, year))
           ),
           .names = "{.fn}_{.col}"),
    .groups = "drop"
  ) %>%
  select(-contains("true_mmr"))

# Reshape for analysis
metrics_long <- metrics %>%
  pivot_longer(
    cols = -sim_id,
    names_to = c("metric", "method"),
    names_pattern = "(.+)_mmr_(.+)",
    values_to = "value"
  )

# Aggregate across replications
summary <- metrics_long %>%
  group_by(metric, method) %>%
  summarise(
    mean = mean(value, na.rm = TRUE),
    sd = sd(value, na.rm = TRUE),
    .groups = "drop"
  )

################################################################################
# 5. CREATE FINDINGS TABLES
################################################################################

# Table 1: Performance by metric
table1 <- summary %>%
  select(metric, method, mean) %>%
  pivot_wider(names_from = method, values_from = mean) %>%
  arrange(metric)

print(table1)

# Table 2: Method rankings
rankings <- summary %>%
  group_by(metric) %>%
  mutate(rank = rank(mean, na.last = TRUE)) %>%
  ungroup() %>%
  select(method, metric, rank) %>%
  pivot_wider(names_from = metric, values_from = rank) %>%
  mutate(
    overall_rank = (2*volatility + max_jump + mape + mae + trend_error) / 6
  ) %>%
  arrange(overall_rank)

print(rankings)

# Table 3: Winner count
winners <- summary %>%
  group_by(metric) %>%
  mutate(best = mean == min(mean, na.rm = TRUE)) %>%
  ungroup() %>%
  filter(best) %>%
  count(method, metric, name = "wins") %>%
  pivot_wider(names_from = metric, values_from = wins, values_fill = 0) %>%
  mutate(total = rowSums(across(where(is.numeric)))) %>%
  arrange(desc(total))

print(winners)

################################################################################
# 6. CREATE PUBLICATION-QUALITY PLOT
################################################################################

plot_data <- all_results %>%
  group_by(year) %>%
  summarise(
    true_mmr = mean(true_mmr),
    across(c(mmr_raw, mmr_ma5, mmr_gam, mmr_bayes_gam),
           list(lo  = ~quantile(.x, 0.25, na.rm = TRUE),
                mid = ~mean(.x,           na.rm = TRUE),
                hi  = ~quantile(.x, 0.75, na.rm = TRUE)),
           .names = "{.col}_{.fn}"),
    .groups = "drop"
  ) %>%
  pivot_longer(
    -c(year, true_mmr),
    names_to      = c("method", "stat"),
    names_pattern = "mmr_(.+)_(lo|mid|hi)"
  ) %>%
  pivot_wider(names_from = stat, values_from = value) %>%
  mutate(
    method = recode(method,
                    raw       = "Observed",
                    ma5       = "MA-5",
                    gam       = "GAM",
                    bayes_gam = "B-GAM"),
    method = factor(method, levels = c("Observed", "MA-5", "GAM", "B-GAM"))
  )

true_line <- distinct(plot_data, year, true_mmr)

method_colors <- c("Observed" = "gray50", "MA-5" = "orange",
                   "GAM"      = "green4", "B-GAM" = "darkblue")

plot_fig <- ggplot(plot_data, aes(x = year, color = method, fill = method)) +
  geom_ribbon(aes(ymin = lo, ymax = hi), alpha = 0.15, color = NA) +
  geom_line(aes(y = mid), linewidth = 0.8) +
  geom_line(data = true_line, aes(x = year, y = true_mmr),
            color = "black", linewidth = 1, inherit.aes = FALSE) +
  scale_color_manual(values = method_colors, name = NULL) +
  scale_fill_manual(values  = method_colors, name = NULL) +
  annotate("text", x = 1990, y = true_line$true_mmr[1] + 1.5,
           label = "True", hjust = 0, size = 3.2, color = "black") +
  labs(
    title    = "MMR smoothing methods: distribution across 1,000 simulations",
    subtitle = "Lines = mean; ribbons = 25th–75th percentile | Greenland scale (800 births/year)",
    x        = "Year",
    y        = "MMR (per 100,000 births)",
    caption  = "True trajectory = high-income country average (1990–2023)"
  ) +
  theme_minimal(base_size = 11) +
  theme(
    plot.title             = element_text(face = "bold", size = 12),
    plot.subtitle          = element_text(size = 9, color = "grey40"),
    plot.caption           = element_text(size = 8, color = "grey50"),
    legend.position        = "inside",
    legend.position.inside = c(0.85, 0.75),
    legend.background      = element_rect(fill = alpha("white", 0.85), color = NA),
    legend.key.width       = unit(1.2, "cm"),
    legend.text            = element_text(size = 9),
    panel.grid.minor       = element_blank()
  )

print(plot_fig)
ggsave("fig2.pdf", plot_fig, width = 7, height = 4.5, units = "in")

################################################################################
# Application to Greenland
################################################################################

d_gl <- read.csv("greenland-births-deaths.csv")

d_gl <- d_gl %>%
  mutate(
    mmr    = (deaths / births) * 100000,
    obs_se = 100000 * sqrt(pmax(deaths, 0.5)) / births
  )

# Apply classical smoothing methods
d_gl_smoothed <- d_gl %>%
  mutate(
    mmr_raw   = mmr,
    mmr_ma3   = smooth_ma(mmr, 3),
    mmr_ma5   = smooth_ma(mmr, 5),
    mmr_exp   = smooth_exp(mmr),
    mmr_hp    = smooth_hp(mmr),
    mmr_gam   = smooth_gam(mmr, year),
    mmr_loess = smooth_loess(mmr, year)
  )

# Fit Bayesian GAM
fit_gl <- brm(
  formula = bf(mmr | se(obs_se, sigma = TRUE) ~ s(year, bs = "tp", k = 10)),
  data    = d_gl,
  family  = gaussian(),
  prior   = c(
    prior(student_t(3, 20, 5.7), class = Intercept),
    prior(normal(0, 20),         class = sds),
    prior(student_t(3, 0, 5.7),  class = sigma)
  ),
  chains  = 4, iter = 2000, warmup = 1000,
  cores   = 4, refresh = 0, silent = 2,
  control = list(adapt_delta = 0.95)
)

gl_fitted <- fitted(fit_gl, probs = c(0.1, 0.9)) %>%
  as_tibble() %>%
  bind_cols(d_gl %>% select(year)) %>%
  rename(mmr_bayes_gam = Estimate, lo = Q10, hi = Q90)

# Combine all methods
d_gl_all <- d_gl_smoothed %>%
  left_join(gl_fitted, by = "year") %>%
  pivot_longer(
    cols      = starts_with("mmr_"),
    names_to  = "method",
    values_to = "value"
  ) %>%
  mutate(
    method = recode(method,
                    mmr_raw       = "Observed",
                    mmr_ma3       = "MA-3",
                    mmr_ma5       = "MA-5",
                    mmr_exp       = "Exp smoothing",
                    mmr_hp        = "HP filter",
                    mmr_gam       = "GAM",
                    mmr_loess     = "LOESS",
                    mmr_bayes_gam = "B-GAM"),
    method = factor(method, levels = c("Observed", "MA-3", "MA-5",
                                       "Exp smoothing", "HP filter",
                                       "GAM", "LOESS", "B-GAM"))
  )

method_colors <- c(
  "Observed"     = "gray50",
  "MA-3"         = "tan",
  "MA-5"         = "orange",
  "Exp smoothing"= "coral",
  "HP filter"    = "purple",
  "GAM"          = "green4",
  "LOESS"        = "firebrick",
  "B-GAM"        = "darkblue"
)

method_widths <- c(
  "Observed"      = 0.4,
  "MA-3"          = 0.6,
  "MA-5"          = 0.6,
  "Exp smoothing" = 0.6,
  "HP filter"     = 0.6,
  "GAM"           = 0.6,
  "LOESS"         = 0.6,
  "B-GAM"         = 1.2
)

method_linetypes <- c(
  "Observed"      = "solid",
  "MA-3"          = "dashed",
  "MA-5"          = "dashed",
  "Exp smoothing" = "dashed",
  "HP filter"     = "dashed",
  "GAM"           = "dashed",
  "LOESS"         = "dashed",
  "B-GAM"         = "solid"
)

fig_gl <- ggplot() +
  geom_ribbon(
    data = gl_fitted,
    aes(x = year, ymin = lo, ymax = hi),
    fill = "darkblue", alpha = 0.12
  ) +
  geom_line(
    data = d_gl_all,
    aes(x = year, y = value, color = method,
        linewidth = method, linetype = method)
  ) +
  geom_point(
    data = d_gl_all %>% filter(method == "Observed"),
    aes(x = year, y = value),
    color = "gray50", size = 1
  ) +
  scale_color_manual(values = method_colors, name = NULL) +
  scale_linewidth_manual(values = method_widths, name = NULL) +
  scale_linetype_manual(values = method_linetypes, name = NULL) +
  guides(
    color     = guide_legend(override.aes = list(linewidth = 1, alpha = 1)),
    linewidth = "none",
    linetype  = "none"
  ) +
  labs(
    title    = "Maternal mortality in Greenland (2002–2023)",
    subtitle = "All smoothing methods | B-GAM with 80% credible interval",
    x        = "Year",
    y        = "MMR (per 100,000 births)",
    caption  = "Zero-death years shown as MMR = 0. Standard errors use a half-count correction."
  ) +
  theme_minimal(base_size = 11) +
  theme(
    plot.title             = element_text(face = "bold", size = 12),
    plot.subtitle          = element_text(size = 9, color = "grey40"),
    plot.caption           = element_text(size = 8, color = "grey50"),
    legend.position        = "inside",
    legend.position.inside = c(0.15, 0.72),
    legend.background      = element_rect(fill = alpha("white", 0.15), color = NA),
    legend.key.width       = unit(1.2, "cm"),
    legend.text            = element_text(size = 9),
    panel.grid.minor       = element_blank()
  )

print(fig_gl)
ggsave("fig3.pdf", fig_gl, width = 7, height = 4.5, units = "in")