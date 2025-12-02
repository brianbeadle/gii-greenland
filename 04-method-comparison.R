################################################################################
# SMOOTHING METHODS COMPARISON FOR SMALL-POPULATION MMR ESTIMATION
# Application: Gender Inequality Index Construction
# Final Version with Tables and Plots
################################################################################

library(tidyverse)
library(zoo)
library(mgcv)
library(mFilter)
library(forecast)
library(brms)
library(patchwork)

set.seed(42)

################################################################################
# 1. GENERATE SIMULATION DATA
################################################################################

years <- 1990:2019
n_years <- length(years)

# Four scenarios representing different "true" underlying MMR trajectories
true_mmr_stable <- exp(4.6 - 0.025 * (years - 1990))
true_mmr_autocorr <- exp(4.6 - 0.025 * (years - 1990) + 
                           arima.sim(n = n_years, list(ar = 0.7), sd = 0.12))
true_mmr_shocks <- true_mmr_stable
true_mmr_shocks[c(8, 18, 25)] <- true_mmr_shocks[c(8, 18, 25)] * c(1.8, 2.3, 1.6)
true_mmr_flat <- rep(85, n_years) + rnorm(n_years, 0, 5)

# Simulation function
simulate_mmr <- function(true_mmr, births, scenario_name, sim_id) {
  deaths <- rpois(n_years, lambda = (true_mmr / 100000) * births)
  observed_mmr <- (deaths / births) * 100000
  obs_se <- sqrt(observed_mmr / births) * 100000
  
  tibble(
    scenario = scenario_name,
    sample_size = births,
    sim_id = sim_id,
    year = years,
    true_mmr = true_mmr,
    observed_mmr = observed_mmr,
    obs_se = obs_se,
    deaths = deaths
  )
}

# Generate simulations
sim_data_all <- expand_grid(
  scenario = c("stable", "autocorr", "shocks", "flat"),
  sample_size = c(800, 1500, 5000),
  sim_id = 1:3
) %>%
  rowwise() %>%
  mutate(
    true_mmr_vec = list(case_when(
      scenario == "stable" ~ true_mmr_stable,
      scenario == "autocorr" ~ true_mmr_autocorr,
      scenario == "shocks" ~ true_mmr_shocks,
      scenario == "flat" ~ true_mmr_flat
    )),
    data = list(simulate_mmr(true_mmr_vec, sample_size, scenario, sim_id))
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
  group_by(scenario, sample_size, sim_id) %>%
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

bayesian_file <- "bayesian_gam_fits.rds"

if (file.exists(bayesian_file)) {
  cat("\n=== LOADING SAVED BAYESIAN GAM RESULTS ===\n")
  all_results <- readRDS(bayesian_file)
  cat("Loaded successfully!\n")
  
} else {
  cat("\n=== FITTING BAYESIAN GAM ===\n")
  cat("This will take ~10-15 minutes...\n\n")
  
  smooth_bayesian_gam <- function(x, year) {
    data_temp <- tibble(mmr = x, year_scaled = scale(year)[,1])
    
    tryCatch({
      fit <- brm(
        mmr ~ s(year_scaled, k = 8),
        data = data_temp,
        family = gaussian(),
        prior = c(
          prior(normal(100, 50), class = Intercept),
          prior(student_t(3, 0, 10), class = sds),
          prior(student_t(3, 0, 50), class = sigma)
        ),
        chains = 2,
        iter = 800,
        warmup = 400,
        cores = 2,
        refresh = 0,
        silent = 2,
        control = list(adapt_delta = 0.9)
      )
      
      fitted(fit)[, "Estimate"]
      
    }, error = function(e) {
      rep(NA_real_, length(x))
    })
  }
  
  bayesian_results <- all_results %>%
    group_by(scenario, sample_size, sim_id) %>%
    nest() %>%
    mutate(
      bayes_gam = map(data, ~{
        cat(sprintf("Bayesian GAM: %s | n=%d | sim=%d\n", 
                    .x$scenario[1], .x$sample_size[1], .x$sim_id[1]))
        smooth_bayesian_gam(.x$observed_mmr, .x$year)
      })
    ) %>%
    unnest(c(data, bayes_gam)) %>%
    rename(mmr_bayes_gam = bayes_gam)
  
  all_results <- all_results %>%
    left_join(
      bayesian_results %>% select(scenario, sample_size, sim_id, year, mmr_bayes_gam),
      by = c("scenario", "sample_size", "sim_id", "year")
    )
  
  # Save for future runs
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
  group_by(scenario, sample_size, sim_id) %>%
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
    cols = -c(scenario, sample_size, sim_id),
    names_to = c("metric", "method"),
    names_pattern = "(.+)_mmr_(.+)",
    values_to = "value"
  )

# Aggregate across replications
summary <- metrics_long %>%
  group_by(scenario, sample_size, metric, method) %>%
  summarise(
    mean = mean(value, na.rm = TRUE),
    sd = sd(value, na.rm = TRUE),
    .groups = "drop"
  )


################################################################################
# 5. CREATE FINDINGS TABLES
################################################################################

cat("\n=== GENERATING TABLES ===\n")

# Table 1: Performance by metric at Greenland scale (n=800)
table1 <- summary %>%
  filter(sample_size == 800) %>%
  select(scenario, metric, method, mean) %>%
  pivot_wider(names_from = method, values_from = mean) %>%
  arrange(metric, scenario)

cat("\nTable 1: Performance Metrics at Greenland Scale (n=800)\n")
print(table1, n = 20)

# Table 2: Method rankings
rankings <- summary %>%
  filter(sample_size == 800) %>%
  group_by(scenario, metric) %>%
  mutate(rank = rank(mean, na.last = TRUE)) %>%
  ungroup() %>%
  group_by(method, metric) %>%
  summarise(avg_rank = mean(rank, na.rm = TRUE), .groups = "drop") %>%
  pivot_wider(names_from = metric, values_from = avg_rank) %>%
  mutate(
    overall_rank = (2*volatility + max_jump + mape + mae + trend_error) / 6
  ) %>%
  arrange(overall_rank)

cat("\nTable 2: Average Rank by Metric (n=800, lower=better)\n")
print(rankings, n = 10)

# Table 3: Winner count
winners <- summary %>%
  filter(sample_size == 800) %>%
  group_by(scenario, metric) %>%
  mutate(best = mean == min(mean, na.rm = TRUE)) %>%
  ungroup() %>%
  filter(best) %>%
  count(method, metric, name = "wins") %>%
  pivot_wider(names_from = metric, values_from = wins, values_fill = 0) %>%
  mutate(total = rowSums(across(where(is.numeric)))) %>%
  arrange(desc(total))

cat("\nTable 3: Number of Wins by Method (n=800)\n")
print(winners, n = 10)


################################################################################
# 6. CREATE PUBLICATION-QUALITY PLOTS
################################################################################

cat("\n=== GENERATING PLOTS ===\n")

# Plot 1: Volatility comparison across methods
plot1 <- summary %>%
  filter(sample_size == 800, metric == "volatility") %>%
  mutate(
    method = recode(method,
                    raw = "Raw",
                    ma3 = "MA-3",
                    ma5 = "MA-5",
                    exp = "Exp. Smooth",
                    hp = "HP Filter",
                    gam = "GAM",
                    loess = "LOESS",
                    bayes_gam = "Bayesian GAM"),
    method = fct_reorder(method, mean)
  ) %>%
  ggplot(aes(x = method, y = mean, fill = method)) +
  geom_col(show.legend = FALSE) +
  geom_errorbar(aes(ymin = mean - sd, ymax = mean + sd), width = 0.2) +
  facet_wrap(~scenario, ncol = 2, scales = "free_y") +
  coord_flip() +
  scale_fill_brewer(palette = "Set3") +
  labs(
    title = "Volatility Comparison at Greenland Scale (n=800)",
    subtitle = "Lower volatility = more stable estimates for composite indicators",
    x = NULL,
    y = "Year-to-Year Volatility (SD of changes)",
    caption = "Error bars show ±1 SD across replications"
  ) +
  theme_minimal(base_size = 11) +
  theme(
    plot.title = element_text(face = "bold"),
    strip.text = element_text(face = "bold"),
    panel.grid.major.y = element_blank()
  )

print(plot1)
ggsave("figure1_volatility_comparison.png", plot1, width = 10, height = 7, dpi = 300)

# Plot 2: MAPE comparison
plot2 <- summary %>%
  filter(sample_size == 800, metric == "mape") %>%
  mutate(
    method = recode(method,
                    raw = "Raw",
                    ma3 = "MA-3",
                    ma5 = "MA-5",
                    exp = "Exp. Smooth",
                    hp = "HP Filter",
                    gam = "GAM",
                    loess = "LOESS",
                    bayes_gam = "Bayesian GAM"),
    method = fct_reorder(method, mean)
  ) %>%
  ggplot(aes(x = method, y = mean, fill = method)) +
  geom_col(show.legend = FALSE) +
  geom_errorbar(aes(ymin = mean - sd, ymax = mean + sd), width = 0.2) +
  facet_wrap(~scenario, ncol = 2, scales = "free_y") +
  coord_flip() +
  scale_fill_brewer(palette = "Set3") +
  labs(
    title = "Mean Absolute Percentage Error at Greenland Scale (n=800)",
    subtitle = "Lower MAPE = better accuracy in recovering true MMR",
    x = NULL,
    y = "MAPE (%)",
    caption = "Error bars show ±1 SD across replications"
  ) +
  theme_minimal(base_size = 11) +
  theme(
    plot.title = element_text(face = "bold"),
    strip.text = element_text(face = "bold"),
    panel.grid.major.y = element_blank()
  )

print(plot2)
ggsave("figure2_mape_comparison.png", plot2, width = 10, height = 7, dpi = 300)

# Plot 3: Overall performance radar/spider chart alternative
plot3 <- rankings %>%
  select(-overall_rank) %>%
  pivot_longer(-method, names_to = "metric", values_to = "rank") %>%
  mutate(
    method = recode(method,
                    raw = "Raw",
                    ma3 = "MA-3",
                    ma5 = "MA-5",
                    exp = "Exp. Smooth",
                    hp = "HP Filter",
                    gam = "GAM",
                    loess = "LOESS",
                    bayes_gam = "Bayesian GAM"),
    metric = recode(metric,
                    volatility = "Volatility",
                    max_jump = "Max Jump",
                    mape = "MAPE",
                    mae = "Median AE",
                    trend_error = "Trend Error")
  ) %>%
  ggplot(aes(x = metric, y = rank, group = method, color = method)) +
  geom_line(linewidth = 1) +
  geom_point(size = 3) +
  scale_y_reverse() +
  scale_color_brewer(palette = "Dark2") +
  labs(
    title = "Average Rank Across All Metrics (n=800)",
    subtitle = "Lower rank = better performance",
    x = NULL,
    y = "Average Rank",
    color = "Method"
  ) +
  theme_minimal(base_size = 11) +
  theme(
    plot.title = element_text(face = "bold"),
    axis.text.x = element_text(angle = 45, hjust = 1),
    legend.position = "right"
  )

print(plot3)
ggsave("figure3_overall_performance.png", plot3, width = 10, height = 6, dpi = 300)

# Plot 4: Example trajectories for ALL scenarios
example_data_all <- all_results %>%
  filter(sample_size == 800, sim_id == 1) %>%
  select(scenario, year, true_mmr, mmr_raw, mmr_ma5, mmr_gam, mmr_bayes_gam) %>%
  pivot_longer(cols = -c(scenario, year), names_to = "method", values_to = "mmr") %>%
  mutate(
    method = recode(method,
                    true_mmr = "True MMR",
                    mmr_raw = "Raw (Observed)",
                    mmr_ma5 = "5-Year MA",
                    mmr_gam = "GAM",
                    mmr_bayes_gam = "Bayesian GAM"),
    method = factor(method, levels = c("True MMR", "Raw (Observed)", 
                                       "5-Year MA", "GAM", "Bayesian GAM")),
    scenario = recode(scenario,
                      stable = "Stable Decline",
                      autocorr = "Autocorrelated",
                      shocks = "With Shocks",
                      flat = "Flat/Stagnant"),
    scenario = factor(scenario, levels = c("Stable Decline", "Autocorrelated", 
                                           "With Shocks", "Flat/Stagnant"))
  )

plot4 <- ggplot(example_data_all, aes(x = year, y = mmr, color = method, linetype = method)) +
  geom_line(linewidth = 0.8) +
  facet_wrap(~scenario, ncol = 2, scales = "free_y") +
  scale_color_manual(
    values = c("True MMR" = "black", 
               "Raw (Observed)" = "red", 
               "5-Year MA" = "orange", 
               "GAM" = "steelblue", 
               "Bayesian GAM" = "darkblue")
  ) +
  scale_linetype_manual(
    values = c("True MMR" = "solid", 
               "Raw (Observed)" = "dotted",
               "5-Year MA" = "dashed", 
               "GAM" = "solid", 
               "Bayesian GAM" = "solid")
  ) +
  labs(
    title = "MMR Smoothing Methods Comparison Across Scenarios",
    subtitle = "Greenland scale (800 births/year) | Single replication example",
    x = "Year",
    y = "MMR (per 100,000 births)",
    color = "Method",
    linetype = "Method",
    caption = "Note: Different scenarios test method robustness to various data patterns"
  ) +
  theme_minimal(base_size = 11) +
  theme(
    plot.title = element_text(face = "bold", size = 13),
    plot.subtitle = element_text(size = 10),
    strip.text = element_text(face = "bold", size = 10),
    legend.position = "bottom",
    legend.title = element_text(face = "bold"),
    panel.grid.minor = element_blank()
  )

print(plot4)
ggsave("figure4_example_trajectory.png", plot4, width = 10, height = 6, dpi = 300)

################################################################################
# END
################################################################################