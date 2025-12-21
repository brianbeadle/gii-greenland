################################################################################
# SMOOTHING METHODS COMPARISON FOR SMALL-POPULATION MMR ESTIMATION
# Application: Gender Inequality Index Construction
# Final Version with Tables and Plots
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

d <- read_excel("raw/hdr-data.xlsx")

d <- d %>%
  select(country, year, indicatorCode, value) %>%
  filter(indicatorCode == "mmr")

str(d)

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

# Mean MMR over time for high-income countries
mmr_high_income <- d %>%
  filter(country %in% high_income_countries,
         indicatorCode == "mmr") %>%
  group_by(year) %>%
  summarise(mean_mmr = mean(as.numeric(value), na.rm = TRUE))

print(mmr_high_income, n=34)

mmr_country_trends <- d %>%
  filter(country %in% high_income_countries,
         indicatorCode == "mmr",
         !is.na(value)) %>%
  mutate(value = as.numeric(value)) %>%
  group_by(country) %>%
  filter(n() >= 20) %>%  # Require at least 20 years of data
  summarise(
    n_years = n(),
    start_mmr = first(value),
    end_mmr = last(value),
    mean_mmr = mean(value),
    sd_mmr = sd(value),
    
    # Linear trend
    trend_coef = coef(lm(value ~ year))[2],
    trend_pval = summary(lm(value ~ year))$coefficients[2, 4],
    
    # Volatility
    volatility = sd(diff(value)),
    max_jump = max(abs(diff(value))),
    
    # Autocorrelation
    ar1_coef = if(n() > 10) cor(value[-n()], value[-1]) else NA_real_,
    
    .groups = "drop"
  ) %>%
  mutate(
    # Classify patterns
    trend_type = case_when(
      trend_coef < -0.2 & trend_pval < 0.05 ~ "Declining",
      abs(trend_coef) <= 0.2 | trend_pval >= 0.05 ~ "Flat",
      TRUE ~ "Other"
    ),
    has_shocks = max_jump > (2 * volatility),
    high_autocorr = ar1_coef > 0.6
  )

# Summary table
trend_summary <- mmr_country_trends %>%
  summarise(
    total_countries = n(),
    declining = sum(trend_type == "Declining"),
    flat = sum(trend_type == "Flat"),
    with_shocks = sum(has_shocks, na.rm = TRUE),
    high_autocorr = sum(high_autocorr, na.rm = TRUE),
    declining_pct = round(100 * declining / total_countries, 1),
    flat_pct = round(100 * flat / total_countries, 1),
    shocks_pct = round(100 * with_shocks / total_countries, 1),
    autocorr_pct = round(100 * high_autocorr / total_countries, 1)
  )

cat("\n=== HIGH-INCOME COUNTRY MMR TREND CLASSIFICATION ===\n")
print(trend_summary)

cat("\n=== COUNTRIES BY PATTERN ===\n")
print(mmr_country_trends %>% 
        select(country, trend_type, has_shocks, high_autocorr, trend_coef) %>%
        arrange(trend_type, desc(abs(trend_coef))))

# Create justification for simulation scenario
cat("\n=== SIMULATION JUSTIFICATION ===\n")
cat(sprintf("Of %d high-income countries with sufficient data:\n", trend_summary$total_countries))
cat(sprintf("- %d (%.1f%%) show declining trends\n", trend_summary$declining, trend_summary$declining_pct))
cat(sprintf("- %d (%.1f%%) show flat/stable trends\n", trend_summary$flat, trend_summary$flat_pct))
cat(sprintf("- %d (%.1f%%) exhibit shock patterns\n", trend_summary$with_shocks, trend_summary$shocks_pct))
cat(sprintf("- %d (%.1f%%) show high autocorrelation\n", trend_summary$high_autocorr, trend_summary$autocorr_pct))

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
  deaths <- rpois(n_years, lambda = (true_mmr / 100000) * births)
  observed_mmr <- (deaths / births) * 100000
  obs_se <- sqrt(observed_mmr / births) * 100000
  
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
sim_data_all <- tibble(sim_id = 1:100) %>%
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

cat("\n=== APPLYING SMOOTHING METHODS ===\n")

smooth_ma <- function(x, window) {
  rollmean(x, k = window, fill = "extend", align = "center")
}

smooth_exp <- function(x) {
  fit <- ets(ts(x), model = "AAN")
  fitted(fit)
}

smooth_hp <- function(x) {
  hp_result <- hpfilter(x, freq = 100)
  hp_result$trend
}

smooth_gam <- function(x, year) {
  data_temp <- tibble(mmr = x, year = year)
  fit <- gam(mmr ~ s(year, k = 8), data = data_temp)
  fitted(fit)
}

smooth_loess <- function(x, year) {
  fit <- loess(x ~ year, span = 0.3)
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

cat("Classical methods applied!\n")

################################################################################
# 3. APPLY BAYESIAN GAM (with saving/loading)
################################################################################

formula <- mmr ~ s(year, bs = "tp", k = 12)

bayesian_file <- "bayesian_gam_fits.rds"

if (file.exists(bayesian_file)) {
  cat("\n=== LOADING SAVED BAYESIAN GAM RESULTS ===\n")
  all_results <- readRDS(bayesian_file)
  cat("Loaded successfully!\n")
  
} else {
  cat("\n=== FITTING BAYESIAN GAM ===\n")
  cat("Setting up parallel processing...\n")
  
  # Set up parallel processing - 10 datasets, use all available workers
  plan(multisession, workers = 10)
  
  smooth_bayesian_gam <- function(x, year) {
    data_temp <- tibble(mmr = x, year = year)
    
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
        chains = 4,
        iter = 1000,
        warmup = 500,
        cores = 1,
        refresh = 0,
        silent = 2,
        control = list(adapt_delta = 0.92)
      )
      
      fitted(fit)[, "Estimate"]
      
    }, error = function(e) {
      rep(NA_real_, length(x))
    })
  }
  
  cat("Fitting Bayesian GAMs in parallel...\n")
  cat("This will take ~5-10 minutes with 10 workers...\n\n")
  
  bayesian_results <- all_results %>%
    group_by(sim_id) %>%
    nest() %>%
    mutate(
      bayes_gam = future_map(data, ~{
        smooth_bayesian_gam(.x$observed_mmr, .x$year)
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

cat("\n=== CALCULATING METRICS ===\n")

calc_volatility <- function(x) {
  sd(diff(x), na.rm = TRUE)
}

calc_trend <- function(mmr, year) {
  if(all(is.na(mmr))) return(NA)
  coef(lm(mmr ~ year, na.action = na.exclude))[2]
}

calc_max_jump <- function(x) {
  max(abs(diff(x)), na.rm = TRUE)
}

metrics <- all_results %>%
  group_by(sim_id) %>%
  summarise(
    across(starts_with("mmr_"), 
           list(
             volatility = ~calc_volatility(.x),
             max_jump = ~calc_max_jump(.x),
             mape = ~mean(abs((.x - true_mmr) / true_mmr)) * 100,
             mae = ~median(abs(.x - true_mmr)),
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

cat("\n=== GENERATING TABLES ===\n")

# Table 1: Performance by metric
table1 <- summary %>%
  select(metric, method, mean) %>%
  pivot_wider(names_from = method, values_from = mean) %>%
  arrange(metric)

cat("\nTable 1: Performance Metrics (n=800, Greenland scale)\n")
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

cat("\nTable 2: Method Rankings (lower=better)\n")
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

cat("\nTable 3: Number of Wins by Method\n")
print(winners)


################################################################################
# 6. CREATE PUBLICATION-QUALITY PLOT
################################################################################

cat("\n=== GENERATING PLOT ===\n")

# Individual replications (sim 1-10)
individual_data <- all_results %>%
  select(sim_id, year, true_mmr, mmr_raw, mmr_ma5, mmr_gam, mmr_bayes_gam) %>%
  pivot_longer(-c(sim_id, year), names_to = "method", values_to = "mmr") %>%
  mutate(
    method = recode(method,
                    true_mmr = "True",
                    mmr_raw = "Observed",
                    mmr_ma5 = "MA-5",
                    mmr_gam = "GAM",
                    mmr_bayes_gam = "B-GAM"),
    method = factor(method, levels = c("True", "Observed", "MA-5", "GAM", "B-GAM")),
    panel_label = paste0("Replication ", sim_id)
  )

# Aggregated (mean across all 10 replications)
aggregated_data <- all_results %>%
  group_by(year) %>%
  summarise(
    true_mmr = mean(true_mmr),
    mmr_raw = mean(mmr_raw),
    mmr_ma5 = mean(mmr_ma5),
    mmr_gam = mean(mmr_gam),
    mmr_bayes_gam = mean(mmr_bayes_gam, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  pivot_longer(-year, names_to = "method", values_to = "mmr") %>%
  mutate(
    method = recode(method,
                    true_mmr = "True",
                    mmr_raw = "Observed",
                    mmr_ma5 = "MA-5",
                    mmr_gam = "GAM",
                    mmr_bayes_gam = "B-GAM"),
    method = factor(method, levels = c("True", "Observed", "MA-5", "GAM", "B-GAM")),
    sim_id = 11,
    panel_label = "Aggregated Mean"
  )

# Combine
plot_data <- individual_data %>%
  filter(sim_id <= 12) %>%
  mutate(panel_label = factor(panel_label, 
                              levels = c(paste0("Replication ", 1:12))))

# Create plot
plot_fig <- ggplot(plot_data, aes(x = year, y = mmr, color = method, linetype = method)) +
  geom_line(linewidth = 0.7) +
  facet_wrap(~panel_label, ncol = 3, scales = "free_y") +  # This should work
  scale_color_manual(
    values = c("True" = "black", "Observed" = "gray50", 
               "MA-5" = "orange", "GAM" = "green4", "B-GAM" = "darkblue")
  ) +
  scale_linetype_manual(
    values = c("True" = "solid", "Observed" = "dotted",
               "MA-5" = "dashed", "GAM" = "solid", "B-GAM" = "solid")
  ) +
  labs(
    title = "MMR Smoothing Methods: Realistic Declining Trajectory",
    subtitle = "Based on high-income country average (1990-2023) | Greenland scale (800 births/year)",
    x = "Year",
    y = "MMR (per 100,000 births)",
    color = "Method",
    linetype = "Method"
  ) +
  theme_minimal(base_size = 9) +
  theme(
    plot.title = element_text(face = "bold", size = 11),
    plot.subtitle = element_text(size = 9),
    strip.text = element_text(face = "bold", size = 8),
    legend.position = "bottom",
    legend.text = element_text(size = 8),
    axis.text = element_text(size = 7)
  )

print(plot_fig)
ggsave("fig1.pdf", plot_fig, width = 8.5, height = 11, units = "in")

################################################################################
# END
################################################################################