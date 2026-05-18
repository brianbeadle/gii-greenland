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

# Set working drive
setwd("C:/Users/brbe/Documents/GitHub/gii-greenland")

################################################################################
# Indicator estimations, health dimension
################################################################################

# Pregnancy-related deaths and live births per year (data set from other paper)
d_birthsdeaths <- read.csv("greenland-births-deaths.csv") # Health dim data set

# Adolescent birth rate (Teen births per 1,000 pop, age 15-19)
d_teenbirths <- read.csv("BEXFERT_20260518-130702.csv") %>% # Teen births
  group_by(taar) %>%
  summarise(teen_births = sum(X)) %>%
  rename(year = taar) %>%
  filter(year >= 1977)

d_teenpop <- read.csv("BEXST6_20260518-131114.csv") %>%    # Female pop
  group_by(time) %>%
  summarise(teen_pop = sum(X)) %>%
  rename(year = time) %>%
  select(year, teen_pop)

d_health <- d_teenbirths %>%
  left_join(d_teenpop, by = "year") %>%
  mutate(teen_birth_rate = (teen_births / teen_pop) * 1000) %>%
  select(-teen_births, -teen_pop)

################################################################################
# Indicator estimations, empowerment dimension
################################################################################


################################################################################
# Indicator dimensions, labor market dimension
################################################################################