# A First Look at Greenland's Gender Inequality Index, 2008–2023

Replication files for Beadle (2026), "A First Look at Greenland's Gender Inequality Index, 2008–2023," submitted to *Demographic Research* as a Descriptive Finding.

The repository contains one R script and the data it reads. Running the script reproduces every number in the paper and Figure 1. Table 1 lists the data sources and Table 2 is printed by the script.

## Software

The results were produced with R 4.5.1 and the following packages.

| Package | Version |
|---|---|
| brms | 2.23.0 |
| cmdstanr | 0.8.0 |
| CmdStan | 2.38.0 |
| tidyverse | 2.0.0 |
| readxl | 1.4.5 |
| ggrepel | 0.9.6 |
| countrycode | 1.9.0 |

CmdStan must be installed through cmdstanr (`cmdstanr::install_cmdstan()`). Fitting the five Bayesian models takes a few minutes on a standard laptop.

## How to run

1. Clone the repository and keep the folder structure shown below.
2. Change the `setwd()` path in line 10 of `gii_greenland.R` to the repository folder.
3. Run the whole script. It prints one list with all reported values and writes `fig1.pdf`.

The list contains the registered maternal deaths and births (`registered`), the five prior specifications (`priors`), sampler diagnostics for the main model (`diagnostics`), the validation against UNDP's published GII (`validation`, `validation_comparators`), the Greenland series (`greenland`), Table 2 (`table2`), the highest-ranked country by year (`ranking`), comparator values (`comparators`), and the robustness checks (`counterfactual`, `parity_2023`, `prob_mmr_up`, `sensitivity`, `mmr_threshold`, `tertiary_2023`).

## Files

| File | Content | Source | Use in the script |
|---|---|---|---|
| `gii_greenland.R` | Complete analysis | Author | Estimates the MMR, computes the GII, runs all checks, and draws Figure 1 |
| `greenland-births-deaths.csv` | Maternal deaths and live births, 1983–2023 | Statistics Greenland, StatBank tables BEELD2 (deaths 1983–2010) and SUXLDA1A (deaths 2002–2023), with live births from BEXFERT | Input to the Bayesian GAM for the maternal mortality ratio |
| `BEXFERT_20260518-130702.csv` | Live births by mother's age | Statistics Greenland, StatBank table BEXFERT | Numerator of the adolescent birth rate (mothers aged 15–19) |
| `BEXST6_20260518-131114.csv` | Women aged 15–19 by year | Statistics Greenland, StatBank table BEXST6 | Denominator of the adolescent birth rate |
| `UDXISCPROH_20260519-114256.csv` | Population aged 16–74 with at least secondary education, by sex, in percent | Statistics Greenland, StatBank table UDEISCPROH | Education indicator of the empowerment dimension |
| `UDXISCPROH_20260603-142430.csv` | Population aged 16–74 with tertiary education (ISCED 2011 level group 3), by sex, in percent | Statistics Greenland, StatBank table UDEISCPROH | Tertiary attainment in 2023, reported in the Discussion |
| `greenland-parliament-annual.csv` | Seats held by women and men in Inatsisartut on 31 December, 2008–2023 | Reconstructed by the author (see below) | Parliamentary indicator of the empowerment dimension |
| `ARXBFB5_old_20260519-111950.csv` | Employment rate by sex, 2008–2015 | Statistics Greenland, discontinued StatBank table ARXBFB5 | Labor market dimension before 2016 |
| `ARXBFB05_20260519-111720.csv` | Employment rate by sex, 2016–2023 | Statistics Greenland, StatBank table ARXBFB05 | Labor market dimension from 2016 |
| `AC597B1_ALL_LATEST.csv` | Maternal mortality ratio, all countries | WHO indicator AC597B1 (UN Maternal Mortality Estimation Inter-Agency Group) | Calibrates the intercept and sigma priors of the Bayesian GAM |
| `CLASS_hist_2025_07_01.xlsx` | Historical income classification, sheet `list` | World Bank, CLASS_hist, version of 1 July 2025 | Restricts the main prior sample to countries classified as high income in every year from 1985 to 2023 |
| `API_SP.DYN.LE00.IN_DS2_en_csv_v2_438051.csv` | Life expectancy at birth, all countries | World Bank, World Development Indicators SP.DYN.LE00.IN | Selects the outcome-matched prior samples (sensitivity analysis) |
| `raw/hdr-data.xlsx` | GII and its components, 1990–2023 | UNDP Human Development Report Office, composite indices time series | Comparator GII values, adolescent birth rates for the matched prior samples, and validation over time |
| `raw/hdr-data-all-2022.xlsx` | GII and its components for all countries, 2022 | UNDP Human Development Report Office | Validation of the GII code against UNDP's published values |
| `fig1.pdf` | Figure 1 | Output of `gii_greenland.R` | GII of Greenland and eight comparators, 2008–2023 |

## Parliamentary seats

### Why an annual series was needed

The GII uses the share of parliamentary seats held by women in each year. UNDP takes this indicator from the Inter-Parliamentary Union (IPU), which does not cover Greenland. Statistics Greenland reports the number of women elected to Inatsisartut only for election years. Seats change hands between elections when members resign, die, or move to other offices, so I reconstructed the composition of Inatsisartut for every year.

### Rules

I count the members holding the 31 seats on 31 December of each year. A member counts when they hold a seat in their own right. Temporary substitutes who sit for members serving in government (langtidssuppleanter) are not counted, because the seat still belongs to the elected member.

The IPU uses 1 January as its reference date (1 February from 2013 to 2019). My value for 31 December of year *t* therefore corresponds to the IPU value for year *t* + 1.

### Sources

1. Term rosters on folkevalgte.dk list the members elected at each election and every later replacement. I started from the elected members and applied each replacement in the order it occurred.
2. Annual reports of the Landsting and Inatsisartut (2007, 2008, 2010, 2012, and 2014–2017) record the dates of seat changes.
3. Statistics Greenland reports the number of women elected at each election in the Statistical Yearbook 2016 (Table 5.2) and in Greenland in Figures 2020 and 2022. I used these counts to check the reconstruction.

I did not use the member lists published on the Government of Greenland website because they include substitutes.

### Verification

The reconstructed count matches Statistics Greenland at every election in the period (2009, 2013, 2014, 2018, and 2021).

Agnethe Davidsen died on 25 November 2007, which left her seat vacant at the start of 2008. The 2008 annual report records that Isak Davidsen entered Inatsisartut on 18 January 2008 but does not state whose seat he took. I assigned him to the vacant seat because no other seat was open at that time.

### Annual composition

Shares are computed as women divided by 31.

| Year | Women | Men | Women (%) | Men (%) | Changes during the year |
|---|---|---|---|---|---|
| 2008 | 12 | 19 | 38.7 | 61.3 | Ellen Christoffersen replaced by Kristian Jeremiassen (7 January). Seat vacant since the death of Agnethe Davidsen filled by Isak Davidsen (18 January). Lene Knüppel replaced by Ane Marie Schmidt Hansen (August or September). Thomas Kristensen replaced by Emilie Olsen (19 September). Jørgen Wæver Johansen left on 30 September and was replaced by a man. |
| 2009 | 12 | 19 | 38.7 | 61.3 | Election on 2 June. Matches Statistics Greenland. |
| 2010 | 12 | 19 | 38.7 | 61.3 | No change in the number of women. |
| 2011 | 12 | 19 | 38.7 | 61.3 | Niels Thomsen replaced by Jørgen-Ole Nyboe Nielsen. |
| 2012 | 12 | 19 | 38.7 | 61.3 | No change. |
| 2013 | 11 | 20 | 35.5 | 64.5 | Election on 12 March. Matches Statistics Greenland. |
| 2014 | 14 | 17 | 45.2 | 54.8 | Election on 28 November. Matches Statistics Greenland. |
| 2015 | 13 | 18 | 41.9 | 58.1 | Juliane Henningsen replaced by Múte B. Egede (November). |
| 2016 | 12 | 19 | 38.7 | 61.3 | Naaja Nathanielsen replaced by Hans Aronsen (August). Andreas Uldum replaced by Michael Rosing. |
| 2017 | 12 | 19 | 38.7 | 61.3 | Kalistat Lund replaced by Debora Kleist (April). Iddimanngiiu Bianco replaced by Kelly Berthelsen (December). |
| 2018 | 11 | 20 | 35.5 | 64.5 | Election on 24 April gave 12 women, matching Statistics Greenland. Sara Olsvig replaced by Aqqa Samuelsen (November). |
| 2019 | 12 | 19 | 38.7 | 61.3 | Niels Thomsen replaced by Anna Wangenheim. |
| 2020 | 12 | 19 | 38.7 | 61.3 | Laura Táunâjik replaced by Jens Danielsen. Aqqa Samuelsen replaced by Mariane Paviasen. |
| 2021 | 10 | 21 | 32.3 | 67.7 | Election on 6 April. Matches Statistics Greenland. |
| 2022 | 10 | 21 | 32.3 | 67.7 | Replacements within the same sex only. |
| 2023 | 10 | 21 | 32.3 | 67.7 | No change in the number of women. |

The file `greenland-parliament-annual.csv` stores the same series with the columns `year`, `seats`, `seats_f`, `seats_m`, and `note`. Names in the file are written without diacritics.

## Citation

Beadle, B. (2026). A first look at Greenland's Gender Inequality Index, 2008–2023. Manuscript submitted to *Demographic Research*.

The maternal mortality method is described in Beadle, B. (2026). Smoothing rare-event development indicators in small isolated populations. A Bayesian GAM approach. SSRN preprint. https://doi.org/10.2139/ssrn.6758847
