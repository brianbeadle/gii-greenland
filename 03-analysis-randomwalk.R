###############################################
# Gender Inequality Index, Greenland
# Beadle
# 16.05.25
###############################################

# Load packages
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
library(brms)
library(minpack.lm)  # for nlsLM (robust NLS)
library(pscl)
library(ggplot2)
library(viridis)

# Set working drive
#setwd("C:/Users/Beadle/Documents/GitHub/gii-greenland")
setwd("C:/Users/brbe/Documents/GitHub/gii-greenland")

############################################################################
# Maternal mortality ratio
# OLD: https://bank.stat.gl/pxweb/en/Greenland/Greenland__BE__BE99/BEXLD2.px/table/tableViewLayout1/
# BEXLD2_20250517-005207 - deaths
###########################################################################

# Load and clean pregnancy-related deaths (source 1)
# Load and clean pregnancy-related deaths (source 1)
preg_deaths1 <- read.csv("raw/SUXLDA1A_20250217-230132.csv") %>%
  select(-causes, -district)
colnames(preg_deaths1)[colnames(preg_deaths1) == 
                         "Underlying.Causes.of.Death..a.list."] <- "deaths"

# Load and clean pregnancy-related deaths (source 2)
preg_deaths2 <- read.csv("raw/BEXLD2_20250517-005207.csv") %>%
  select(-cause.of.death)
colnames(preg_deaths2)[colnames(preg_deaths2) == "Deaths"] <- "deaths"

# Combine the two death datasets
preg_deaths <- bind_rows(preg_deaths2, preg_deaths1)
rm(preg_deaths1, preg_deaths2)

# Load and clean live births data
preg_births <- read.csv("raw/BEXFERT_20250517-010138.csv")
colnames(preg_births)[colnames(preg_births) == 
                        "Live.births.by.Greenland.s.administrative.division"] <- "births"
preg_births <- preg_births %>%
  filter(time > 1982)

# Merge deaths and births data by year
mmr <- left_join(preg_deaths, preg_births, by = "time") %>%
  mutate(
    mmr = (deaths / births) * 100000,
    # Create indicator for modeling
    death_occurred = ifelse(deaths > 0, 1, 0)
  )

# Calculate global MMR reference
global_mmr <- sum(mmr$deaths, na.rm = TRUE) / sum(mmr$births, na.rm = TRUE) * 100000

# Plot annual MMR with global average reference line
plot1 <- ggplot(mmr, aes(x = time, y = mmr)) +
  geom_line(color = "blue", size = 1) +                         # Solid line for country MMR
  geom_hline(yintercept = global_mmr, linetype = "dashed", color = "gray", size = 1) +  # Dashed line for global avg
  labs(
    title = "MMR",
    #subtitle = "Dashed line = a",
    x = "Year",
    y = "MMR (deaths per 100,000 live births)"
  ) +
  theme_minimal()

print(plot1)

ggsave("03-mmr-raw.pdf", plot = plot1, width = 7, height = 4, units = "in")

#########################################
# Competing smoothing methods
#########################################

# GAM smoothing
mmr_gam <- gam(mmr ~ s(time, k = 7), data = mmr, weights = births, method = "REML")
mmr$mmr_smooth <- predict(mmr_gam)

# Bayesian model
bayes_rate_model <- brm(
  bf(deaths ~ s(time, k = 7) + offset(log(births))),
  data = mmr,
  family = negbinomial(link = "log", link_shape = "log"),  # Log-link for both mean and shape
  prior = c(
    prior(normal(-5, 2), class = "Intercept"),
    prior(normal(0, 1), class = "b"),
    prior(exponential(1), class = "sds"),
    prior(normal(0, 1), class = "shape")  # Constrains dispersion on log scale
  ),
  control = list(adapt_delta = 0.95),
  cores = 4,
  iter = 4000,
  file = "03-bayesmmr.rds"
)

posterior_rates <- posterior_epred(bayes_rate_model) / mmr$births * 100000
mmr$mmr_bayes <- apply(posterior_rates, 2, median)

# Adaptive window moving average
adaptive_ma <- function(deaths, births, target_births = 3000) {
  n <- length(deaths)
  smoothed <- numeric(n)
  
  for (i in 1:n) {
    window_size <- 0
    left <- i
    right <- i
    total_births <- 0
    
    while (total_births < target_births && (left > 1 || right < n)) {
      if (left > 1) {
        left <- left - 1
        total_births <- total_births + births[left]
      }
      
      if (right < n && total_births < target_births) {
        right <- right + 1
        total_births <- total_births + births[right]
      }
    }
  
    smoothed[i] <- sum(deaths[left:right]) / sum(births[left:right]) * 100000
  }
  
  return(smoothed)
}

mmr$mmr_adaptive <- adaptive_ma(mmr$deaths, mmr$births, target_births = 5000)

# Add global reference
mmr$global_mmr <- global_mmr

# Compare all approaches
print(mmr[, c("time", "mmr", "mmr_smooth", "mmr_bayes",
              "mmr_adaptive", "global_mmr")])

# Visualization
mmr_long <- mmr %>%  # add mmr back here if needed
  select(time, mmr_smooth, mmr_bayes,
          mmr_adaptive, global_mmr) %>%
  pivot_longer(cols = -time, names_to = "measure", values_to = "value")

plot2 <- ggplot(mmr_long, aes(x = time, y = value, color = measure, linetype = measure)) +
  geom_line(linewidth = 1) +
  scale_linetype_manual(values = c("dashed", rep("solid", 5))) +
  scale_color_viridis_d() +
  labs(
    title = "MMR Estimation Comparison",
    subtitle = paste("Global reference:", round(global_mmr, 2), "per 100k"),
    x = "Year",
    y = "MMR"
  ) +
  theme_minimal() +
  theme(
    legend.position = "bottom",
    legend.box = "vertical"
  )

print(plot2)

ggsave("03-mmr-comparison.pdf", plot = plot2, width = 7, height = 4, units = "in")

# Create new data object for all GII indicators
d <- mmr[, c("time", "mmr", "mmr_smooth", "mmr_bayes",
                      "mmr_adaptive", "global_mmr")] %>%
  filter(time > 2001, time < 2023)

rm(mmr, mmr_gam, mmr_long, preg_births, 
   preg_deaths, plot1, plot2, bayes_rate_model, posterior_rates)

#################################################################################
# Adolescent birth rate
################################################################################

# Number of births to mothers age 12-19
teen_births <- read.csv("raw/BEXFERT_20250217-234155.csv")

teen_births <- teen_births %>%
  select(-mother.s.place.of.birth)

colnames(teen_births)[colnames(teen_births) == 
                        "mother.s.age"] <- "age"
colnames(teen_births)[colnames(teen_births) == 
                        "Live.births.by.Greenland.s.administrative.division"] <- "teen_births"

teen_births <- teen_births %>%
  group_by(time) %>%
  filter(time < 2023) %>%
  summarise(teen_births = sum(teen_births, na.rm = TRUE))

#Total girls in country age 12-19
teen_total <- read.csv("raw/BEXST6_20250218-001652.csv")

teen_total <- teen_total %>%
  select(-citizenship, -gender)

colnames(teen_total)[colnames(teen_total) == "Population"] <- "teen_total"

teen_total <- teen_total %>%
  mutate(time = as.integer(time)) %>%
  group_by(time) %>%
  filter(time < 2023) %>%
  summarise(teen_total = sum(teen_total, na.rm = TRUE))

# Indicator estimation
d <- d %>%
  mutate(abr = (pull(teen_births) / pull(teen_total)) * 1000) %>%
  select(-starts_with("teen_"))

rm(teen_births, teen_total)

#############################################################################
# Gender share of parliament seats
############################################################################

d <- d %>%
  mutate(pr_f = 0.226) %>%
  mutate(
    pr_f = ifelse(time >= 2005 & time < 2009, 0.258, pr_f),
    pr_f = ifelse(time >= 2010 & time < 2013, 0.29, pr_f),
    pr_f = ifelse(time >= 2014 & time < 2018, 0.323, pr_f),
    pr_f = ifelse(time >= 2018, 0.387, pr_f)
  ) %>%
  mutate(pr_m = 0.226) %>%
  mutate(
    pr_m = ifelse(time >= 2005 & time < 2009, 0.742, pr_m),
    pr_m = ifelse(time >= 2010 & time < 2013, 0.71, pr_m),
    pr_m = ifelse(time >= 2014 & time < 2018, 0.677, pr_m),
    pr_m = ifelse(time >= 2018, 0.613, pr_m)
  ) 

d <- d %>%
  mutate(pr_f = pr_f * 100) %>%
  mutate(pr_m = pr_m * 100)

############################################################################
# Proportion of pop with at least some secondary education
############################################################################

# This is easy in GL, as it is mandated for all
d <- d %>%
  mutate(
    #se_m = se_m / 100,
    #se_f = se_f / 100
    se_f = 1,
    se_m = 1
  )

##########################################################################
# Labor force participation rate (2 files)
##########################################################################

# Current file
lfpr_new <- read.csv("raw/ARXBFB05_20250218-203038.csv")

lfpr_new <- lfpr_new %>%
  select(-inventory.variable)

colnames(lfpr_new)[colnames(lfpr_new) == 
         "Main.employment.and.employment.rate.for.permanent.residents"] <- "emprate"

lfpr_new <- lfpr_new %>%
  pivot_wider(names_from = gender, values_from = emprate)

colnames(lfpr_new)[colnames(lfpr_new) == "Men"] <- "lfpr_m"
colnames(lfpr_new)[colnames(lfpr_new) == "Women"] <- "lfpr_f"

# Old file
lfpr_old <- read.csv("raw/ARXBFB6_old_20250218-203313.csv")

lfpr_old <- lfpr_old %>%
  select(-inventory.variable)

colnames(lfpr_old)[colnames(lfpr_old) == 
         "Main.employment.and.employment.rate.for.permanent.residents"] <- "emprate"

lfpr_old <- lfpr_old %>%
  pivot_wider(names_from = gender, values_from = emprate)

colnames(lfpr_old)[colnames(lfpr_old) == "Men"] <- "lfpr_m"
colnames(lfpr_old)[colnames(lfpr_old) == "Women"] <- "lfpr_f"

# Combining and merging old and new objects
lfpr_old <- lfpr_old %>%
  filter(time <= 2015)

lfpr <- bind_rows(lfpr_new, lfpr_old)

d <- d %>%
  left_join(lfpr, by = "time") %>%
  mutate(lfpr_m = lfpr_m /100) %>%
  mutate(lfpr_f = lfpr_f / 100)

rm(lfpr_new, lfpr_old, lfpr)

###########################
# Final data prep 

d <- d %>%
  filter(time > 2007) %>%
  rename(year = time) %>%
  mutate(
    country = "Greenland",  
    mmr = ifelse(mmr < 10, 10, mmr) 
  )

#####################################################################################
#####################################################################################
# UN data and index estimations
#####################################################################################
#####################################################################################

# Data merge
d2 <- read_excel("raw/hdr-data.xlsx")

d2 <- d2 %>%
  select(-countryIsoCode, 
         -indexCode, 
         -index, 
         -dimension, 
         -note,
         -indicator) %>%
  filter(year > 2007, year < 2023) %>%
  pivot_wider(
    names_from = indicatorCode,
    values_from = value
  ) %>%
  mutate(
    across(c(abr, gii, mmr, pr_f, pr_m), as.numeric),
    across(c(lfpr_f, lfpr_m, se_f, se_m), ~ as.numeric(.) / 100),
    year = as.integer(year),
    mmr = ifelse(mmr < 10, 10, mmr)
  ) %>%
  mutate(pr_f = ifelse(pr_f == 0, 0.01, pr_f), # IMPORTANT
         se_f = ifelse(se_f == 0, 0.01, se_f), # Setting floors 
         lfpr_f = pmax(lfpr_f, 0.01)) %>%      # For extreme countries
  filter(!is.na(gii)) # Removing missing

d3 <- bind_rows(d2, d) %>%
  arrange(country, year)

# Dimension calculations
d3 <- d3 %>%
  mutate(health = (sqrt((10 / mmr) * (1 / abr)) + 1) / 2) %>%
  mutate(empowerment = (sqrt(pr_f * se_f) + sqrt(pr_m * se_m)) / 2) %>%
  mutate(labor = (lfpr_f + lfpr_m) / 2) %>%
  # Gender-specific calculations
  mutate(female = (sqrt((10 / mmr) * (1 / abr)) * sqrt(pr_f * se_f) * lfpr_f)^(1/3)) %>%
  mutate(male = (1 * sqrt(pr_m * se_m) * lfpr_m)^(1/3)) %>%
  # Harmonic mean
  mutate(harmean = ((1/2) * ((1 / female) + (1 / male)))^(-1)) %>%
  # Dimension calculations
  mutate(dims = (health * empowerment * labor)^(1/3)) %>%
  # Test GII 
  mutate(gii2 = 1 - (harmean / dims))

# Checking consistency with UN GII estimations
d4 <- d3 %>%
  filter(country != "Greenland") %>%
  mutate(gii_diff = gii - gii2)

# Corrected ggplot - using d4 and proper aesthetics
plot3 <- ggplot(d4, aes(x = gii, y = gii2)) +
  geom_point(color = "blue") + 
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "red") +
  labs(title = "Comparison of GII from UN and estimated GII",
       x = "UN GII",
       y = "Calculated GII") +
  theme_minimal() +
  theme(legend.position = "none")

print(plot3)

ggsave("03-gii-comparison.pdf", plot = plot3, width = 7, height = 4, units = "in")

rm(plot3, d2, d4)

################################################
# Modified code to show dimension measurements in rankings
################################################

# Keep the dimensions in the data frame instead of removing them after calculation
# First calculate the invariant components
d <- d %>%
  mutate(
    empowerment = (sqrt(pr_f * se_f) + sqrt(pr_m * se_m)) / 2,
    labor = (lfpr_f + lfpr_m) / 2
  )

# Now run the MMR variants loop
mmr_variants <- c("mmr", "mmr_smooth", "mmr_bayes", "mmr_adaptive", "global_mmr")

for (i in seq_along(mmr_variants)) {
  mmr_col <- mmr_variants[i]
  gii_name <- paste0("gii", ifelse(i == 1, "", i))  # gii1 is just "gii"
  health_name <- paste0("health", ifelse(i == 1, "", i))
  
  d <- d %>%
    mutate(
      !!health_name := (sqrt((10 / !!sym(mmr_col)) * (1 / abr)) + 1) / 2,
      female = (sqrt((10 / !!sym(mmr_col)) * (1 / abr)) * sqrt(pr_f * se_f) * lfpr_f)^(1/3),
      male = (1 * sqrt(pr_m * se_m) * lfpr_m)^(1/3),
      harmean = ((1/2) * ((1 / female) + (1 / male)))^(-1),
      dims = (!!sym(health_name) * empowerment * labor)^(1/3),
      !!gii_name := 1 - (harmean / dims)
    ) %>%
    select(-female, -male, -harmean, -dims)  # Keep the health dimensions
}

############################################################################################
# Modified Results Section
############################################################################################

# Extract Greenland data with all GII variants and dimensions for 2022
if("year" %in% colnames(d)) {
  # Extract Greenland data with all GII variants for 2022
  d <- d %>%
    filter(country == "Greenland", year == 2022) %>%
    select(country, 
           gii, gii2, gii3, gii4, gii5, 
           health, health2, health3, health4, health5,
           empowerment, labor,
           mmr, mmr_smooth, mmr_bayes, mmr_adaptive, global_mmr)
} else {
  # If no year column, assume the data is already for 2022
  d <- d %>%
    filter(country == "Greenland") %>%
    select(country, 
           gii, gii2, gii3, gii4, gii5, 
           health, health2, health3, health4, health5,
           empowerment, labor,
           mmr, mmr_smooth, mmr_bayes, mmr_adaptive, global_mmr)
}

# Check if 'year' exists in d3
has_year_column <- "year" %in% colnames(d3)

# Create separate dataframes for each Greenland GII variant to merge with d3
gii_variants <- c("gii", "gii2", "gii3", "gii4", "gii5")
health_variants <- c("health", "health2", "health3", "health4", "health5")
mmr_cols <- c("mmr", "mmr_smooth", "mmr_bayes", "mmr_adaptive", "global_mmr")
ranking_results <- list()

for (i in seq_along(gii_variants)) {
  variant <- gii_variants[i]
  health_var <- health_variants[i]
  mmr_label <- mmr_variants[i]
  mmr_col <- mmr_cols[i]
  
  # Create a descriptive name for this variant
  variant_label <- case_when(
    i == 1 ~ "Standard MMR",
    i == 2 ~ "Smoothed MMR",
    i == 3 ~ "Bayesian MMR",
    i == 4 ~ "Adaptive MMR",
    i == 5 ~ "Global MMR"
  )
  
  # Select Greenland data for this variant, including dimensions
  greenland_variant <- d %>%
    select(country, 
           !!sym(variant), 
           !!sym(health_var), 
           empowerment, 
           labor, 
           !!sym(mmr_col)) %>%
    rename(greenland_gii = !!sym(variant),
           greenland_health = !!sym(health_var),
           greenland_mmr = !!sym(mmr_col))
  
  # First, ensure we have health, empowerment, and labor dimensions in d3
  # If they don't exist, calculate them
  if (!"health" %in% colnames(d3)) {
    d3 <- d3 %>%
      mutate(health = (sqrt((10 / mmr) * (1 / abr)) + 1) / 2,
             empowerment = (sqrt(pr_f * se_f) + sqrt(pr_m * se_m)) / 2,
             labor = (lfpr_f + lfpr_m) / 2)
  }
  
  # Merge with main dataset, handling the year column if it exists
  if(has_year_column) {
    merged_data <- d3 %>%
      # Filter for 2022 if year column exists
      filter(year == 2022, country != "Greenland") %>%
      # Select relevant columns including dimensions
      select(country, gii, health, empowerment, labor, mmr) %>%
      # Add Greenland with the specific GII variant
      bind_rows(
        greenland_variant %>%
          rename(gii = greenland_gii,
                 health = greenland_health,
                 mmr = greenland_mmr) %>%
          mutate(variant_source = mmr_label)
      )
  } else {
    merged_data <- d3 %>%
      # Just filter out Greenland if no year column
      filter(country != "Greenland") %>%
      # Select relevant columns including dimensions
      select(country, gii, health, empowerment, labor, mmr) %>%
      # Add Greenland with the specific GII variant
      bind_rows(
        greenland_variant %>%
          rename(gii = greenland_gii,
                 health = greenland_health,
                 mmr = greenland_mmr) %>%
          mutate(variant_source = mmr_label)
      )
  }
  
  # Create rankings
  rankings <- merged_data %>%
    arrange(gii) %>%
    mutate(rank = row_number())
  
  # Find Greenland's position
  greenland_rank <- rankings %>%
    filter(country == "Greenland") %>%
    pull(rank)
  
  # Store results
  ranking_results[[i]] <- list(
    variant_name = variant_label,
    mmr_source = mmr_label,
    rankings = rankings,
    greenland_rank = greenland_rank
  )
}

# Display results
# Display the top 10 and bottom 10 countries once (using the first variant)
cat("\n\n========================================================\n")
cat("Overall GII Rankings with Dimensions (Top and Bottom Countries)\n")
cat("========================================================\n")

# Get top 10 and bottom 10 countries from the first variant
top_countries <- ranking_results[[1]]$rankings %>% 
  head(10) %>%
  select(rank, country, gii, health, empowerment, labor, mmr)

bottom_countries <- ranking_results[[1]]$rankings %>% 
  tail(10) %>%
  select(rank, country, gii, health, empowerment, labor, mmr)

# Print overall results with dimensions
cat("\nTop 10 Countries with Dimensions:\n")
print(kable(top_countries, digits = 3))

cat("\nBottom 10 Countries with Dimensions:\n")
print(kable(bottom_countries, digits = 3))

# Now show Greenland's position in each variant with 5 countries above and below
for (i in seq_along(ranking_results)) {
  cat("\n\n========================================================\n")
  cat(paste0("GII Rankings using ", ranking_results[[i]]$variant_name, 
             " (based on ", ranking_results[[i]]$mmr_source, ")\n"))
  cat("========================================================\n")
  
  # Get Greenland's rank
  greenland_rank <- ranking_results[[i]]$greenland_rank
  total_countries <- nrow(ranking_results[[i]]$rankings)
  
  # Get 5 countries above and 5 below Greenland
  start_rank <- max(1, greenland_rank - 5)
  end_rank <- min(total_countries, greenland_rank + 5)
  
  neighbor_countries <- ranking_results[[i]]$rankings %>% 
    filter(rank >= start_rank, rank <= end_rank) %>%
    select(rank, country, gii, health, empowerment, labor, mmr)
  
  # Highlight Greenland in the results
  cat("\nGreenland (Rank ", greenland_rank, " out of ", total_countries, 
      ") and Neighboring Countries:\n", sep="")
  print(kable(neighbor_countries, digits = 3))
  
  # Extract Greenland's specific dimensions for this variant
  greenland_dimensions <- ranking_results[[i]]$rankings %>%
    filter(country == "Greenland") %>%
    select(rank, country, gii, health, empowerment, labor, mmr)
  
  # Display Greenland's detailed dimensions
  cat("\nDetailed Dimensions for Greenland using", ranking_results[[i]]$variant_name, ":\n")
  
  # Create a tidy table of dimensions
  dimensions_table <- data.frame(
    Dimension = c("GII", "Health", "Empowerment", "Labor", "MMR"),
    Value = c(greenland_dimensions$gii[1], 
              greenland_dimensions$health[1], 
              greenland_dimensions$empowerment[1], 
              greenland_dimensions$labor[1],
              greenland_dimensions$mmr[1]),
    Description = c(
      "Gender Inequality Index (lower is better)",
      "Health dimension (higher is better)",
      "Empowerment dimension (higher is better)",
      "Labor dimension (higher is better)",
      "Maternal Mortality Ratio (deaths per 100,000 live births)"
    )
  )
  
  print(kable(dimensions_table, digits = 4))
}

# Create a summary table showing Greenland's rank in each variant with all dimensions
greenland_summary <- lapply(ranking_results, function(x) {
  d <- x$rankings %>% filter(country == "Greenland")
  
  data.frame(
    Variant = x$variant_name,
    MMR_Source = x$mmr_source,
    Rank = x$greenland_rank,
    Total_Countries = nrow(x$rankings),
    GII = d$gii,
    Health = d$health,
    Empowerment = d$empowerment,
    Labor = d$labor,
    MMR = d$mmr
  )
}) %>% bind_rows()

# Calculate percentile for each variant
greenland_summary$Percentile <- (greenland_summary$Rank / greenland_summary$Total_Countries) * 100

cat("\n\nSummary of Greenland's GII Rankings and Dimensions Across Variants:\n")
print(kable(greenland_summary, digits = 3))

# Create visualizations using ggplot2

# Prepare data for dimension comparison
dimension_data <- data.frame(
  Variant = rep(greenland_summary$Variant, 3),
  Dimension = c(rep("Health", 5), rep("Empowerment", 5), rep("Labor", 5)),
  Value = c(greenland_summary$Health, 
            rep(greenland_summary$Empowerment[1], 5), 
            rep(greenland_summary$Labor[1], 5))
)

# 1. GII Values Plot
plot_gii <- ggplot(greenland_summary, aes(x = Variant, y = GII)) +
  geom_bar(stat = "identity", fill = "skyblue") +
  labs(title = "Greenland GII Estimates by MMR Method",
       x = "MMR Calculation Method",
       y = "GII Value (lower is better)") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        plot.title = element_text(hjust = 0.5))

# 2. Ranking Percentiles Plot
plot_rank <- ggplot(greenland_summary, aes(x = Variant, y = Percentile)) +
  geom_bar(stat = "identity", fill = "salmon") +
  labs(title = "Greenland Ranking Position by MMR Method",
       x = "MMR Calculation Method",
       y = "Percentile (lower is better)") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        plot.title = element_text(hjust = 0.5))

# 3. Health Dimension Plot
plot_health <- ggplot(greenland_summary, aes(x = Variant, y = Health)) +
  geom_bar(stat = "identity", fill = "lightgreen") +
  labs(title = "Health Dimension by MMR Method",
       x = "MMR Calculation Method",
       y = "Health Dimension Value (higher is better)") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        plot.title = element_text(hjust = 0.5))

# 4. Comparison of Dimensions
plot_dimensions <- ggplot(dimension_data, aes(x = Dimension, y = Value, fill = Variant)) +
  geom_bar(stat = "identity", position = "dodge") +
  scale_fill_viridis_d() +
  labs(title = "Comparison of Dimensions Across MMR Methods",
       x = "Dimension",
       y = "Dimension Value (higher is better)",
       fill = "MMR Method") +
  theme_minimal() +
  theme(plot.title = element_text(hjust = 0.5),
        legend.position = "bottom")

# 5. MMR vs GII Scatter Plot
plot_mmr_gii <- ggplot(greenland_summary, aes(x = MMR, y = GII)) +
  geom_point(size = 3, aes(color = Variant)) +
  geom_text(aes(label = Variant), vjust = -0.8, hjust = 0.5) +
  scale_color_viridis_d() +
  labs(title = "Effect of MMR on Greenland's GII",
       x = "Maternal Mortality Ratio (MMR)",
       y = "Gender Inequality Index (GII)") +
  theme_minimal() +
  theme(plot.title = element_text(hjust = 0.5),
        legend.position = "none")

# Print the plots
print(plot_gii)
print(plot_rank)
print(plot_health)
print(plot_dimensions)
print(plot_mmr_gii)

# Save the plots
#ggsave("greenland_gii_values.pdf", plot = plot_gii, width = 8, height = 5, units = "in")
#ggsave("greenland_ranking.pdf", plot = plot_rank, width = 8, height = 5, units = "in")
#ggsave("greenland_health_dimension.pdf", plot = plot_health, width = 8, height = 5, units = "in")
#ggsave("greenland_dimensions_comparison.pdf", plot = plot_dimensions, width = 10, height = 6, units = "in")
#ggsave("greenland_mmr_gii_relationship.pdf", plot = plot_mmr_gii, width = 8, height = 5, units = "in")