# Greenland Gender Inequality Index code and data

This repository contains the data and code files to replicate the results from the paper "A first look at Greenland's Gender Inequality Index, 2008–2023"

# Files

The table below provides descriptions of the files included in this repository. All files are stored in one folder, and the only change needed before running the code is the `setwd()` path in line 10 of `gii_greenland.R`. The results were produced with R 4.5.1 (R Core Team 2025), brms 2.23.0 (Bürkner 2017), cmdstanr 0.8.0 (Gabry et al. 2024), CmdStan 2.38.0 (Carpenter et al. 2017), tidyverse 2.0.0, readxl 1.4.5, ggrepel 0.9.6, and countrycode 1.9.0. Fitting the five Bayesian models takes a few minutes on a standard laptop.

## Repository files

| Name | Description | Source |
|------|-------------|--------|
| `gii_greenland.R` | Primary code file. Computes the Greenland indicators, calibrates the priors and estimates the maternal mortality ratio with the Bayesian GAM, computes and validates the GII, compares Greenland with eight circumpolar countries, runs the sensitivity checks, generates Figure 1, and prints all values reported in the manuscript as one list | Author, following Beadle (2026) and UNDP (2025b) |
| `greenland-births-deaths.csv` | Maternal deaths and live births, 1983–2023, compiled from the three files below | Statistics Greenland (2012, 2026b, 2026e) |
| `BEXFERT_20260315-111333.xlsx` | Live births, source of the births in `greenland-births-deaths.csv` | Statistics Greenland (2026b) |
| `SUXLDA1A_20260315-111911.xlsx` | Underlying causes of death, source of the maternal deaths in `greenland-births-deaths.csv` | Statistics Greenland (2026e) |
| `SUXLDA1A_20260908-141535.csv` | Underlying causes of death, later download of the same table | Statistics Greenland (2026e) |
| `greenland-parliament-annual.csv` | Seats held by women and men in Inatsisartut on 31 December, 2008–2023 (see complete description below) | Author, based on Folkevalgte.dk (2026), Inatsisartut (2007–2017, 2026), and Statistics Greenland (2016, 2020, 2022) |
| `BEXFERT_20260518-130702.csv` | Live births by mother's age, numerator of the adolescent birth rate | Statistics Greenland (2026b) |
| `BEXST6_20260518-131114.csv` | Population by age and sex, denominator of the adolescent birth rate | Statistics Greenland (2026c) |
| `UDXISCPROH_20260519-114256.csv` | Share of the population aged 16–74 with at least lower secondary education, by sex | Statistics Greenland (2026a) |
| `UDXISCPROH_20260603-142430.csv` | Share of the population aged 16–74 with tertiary education, by sex, reported in the Discussion | Statistics Greenland (2026a) |
| `ARXBFB5_old_20260519-111950.csv` | Employment rate by sex, 2008–2015 | Statistics Greenland (2023) |
| `ARXBFB05_20260519-111720.csv` | Employment rate by sex, 2016–2023 | Statistics Greenland (2026d) |
| `AC597B1_ALL_LATEST.csv` | Maternal mortality ratio for all countries, used to calibrate the priors | WHO (2025) |
| `CLASS_hist_2025_07_01.xlsx` | Historical income classification, used to select the main prior sample | World Bank (2025) |
| `API_SP.DYN.LE00.IN_DS2_en_csv_v2_438051.csv` | Life expectancy at birth, used to select the outcome-matched prior samples | World Bank (2026) |
| `hdr-data.xlsx` | GII and its components, 1990–2023, used for the comparator countries and the matched prior samples | UNDP (2025a) |
| `hdr-data-all-2022.xlsx` | GII and its components for all countries in 2022, used for validation | UNDP (2025a) |
| `fig1.pdf` | GII for Greenland and eight circumpolar countries, 2008–2023, with the 80% credible interval for Greenland | Output of `gii_greenland.R` |

# Data

All Greenland data except the parliamentary seats were downloaded from StatBank Greenland and are used without modification. The comparator data are UNDP's published values, and the World Bank and WHO data are used only to calibrate the priors for the maternal mortality ratio.

## Parliamentary seats

The GII uses the share of parliamentary seats held by women. UNDP takes this indicator from the Inter-Parliamentary Union (IPU), which does not cover Greenland, and Statistics Greenland reports the number of women elected only for election years. Since seats change hands between elections when members resign, die, or move to other offices, I reconstructed the composition of Inatsisartut, the 31-seat parliament, for every year.

The series counts the members holding a seat on 31 December of each year. Temporary substitutes for members serving in government (langtidssuppleanter) are not counted, because the seat still belongs to the elected member. The IPU uses 1 January as its reference date (1 February from 2013 to 2019), so my value for 31 December of year *t* corresponds to the IPU value for year *t* + 1.

The reconstruction starts from the term rosters on Folkevalgte.dk (2026), which list the members elected at each election and every later replacement. The dates of seat changes are taken from the annual reports of the Landsting and Inatsisartut for 2007, 2008, 2010, 2012, and 2014–2017 (Inatsisartut 2007–2017), and current members are listed by Inatsisartut (2026). The member lists on the Government of Greenland website are not used because they include substitutes. The reconstructed counts match the number of women elected reported by Statistics Greenland (2016, 2020, 2022) at every election in the period (2009, 2013, 2014, 2018, and 2021).

One assignment is inferred. Agnethe Davidsen died on 25 November 2007, leaving her seat vacant at the start of 2008. The 2008 annual report records that Isak Davidsen entered Inatsisartut on 18 January 2008 but does not state whose seat he took. He is assigned to the vacant seat because no other seat was open at that time.

The file `greenland-parliament-annual.csv` contains the variables below. Names in the `note` variable are written without diacritics.

| Variable | Description |
|----------|-------------|
| `year` | Calendar year (composition on 31 December) |
| `seats` | Total number of seats (31) |
| `seats_f` | Seats held by women |
| `seats_m` | Seats held by men |
| `note` | Elections and seat changes during the year |

The table below shows the annual composition, with shares computed as seats divided by 31.

| Year | Women | Men | Women (%) | Men (%) | Changes during the year |
|------|-------|-----|-----------|---------|-------------------------|
| 2008 | 12 | 19 | 38.7 | 61.3 | Ellen Christoffersen replaced by Kristian Jeremiassen (7 January). Seat vacant since the death of Agnethe Davidsen filled by Isak Davidsen (18 January). Lene Knüppel replaced by Ane Marie Schmidt Hansen (August or September). Thomas Kristensen replaced by Emilie Olsen (19 September). Jørgen Wæver Johansen left on 30 September and was replaced by a man |
| 2009 | 12 | 19 | 38.7 | 61.3 | Election on 2 June, matching Statistics Greenland |
| 2010 | 12 | 19 | 38.7 | 61.3 | No change in the number of women |
| 2011 | 12 | 19 | 38.7 | 61.3 | Niels Thomsen replaced by Jørgen-Ole Nyboe Nielsen |
| 2012 | 12 | 19 | 38.7 | 61.3 | No change |
| 2013 | 11 | 20 | 35.5 | 64.5 | Election on 12 March, matching Statistics Greenland |
| 2014 | 14 | 17 | 45.2 | 54.8 | Election on 28 November, matching Statistics Greenland |
| 2015 | 13 | 18 | 41.9 | 58.1 | Juliane Henningsen replaced by Múte B. Egede (November) |
| 2016 | 12 | 19 | 38.7 | 61.3 | Naaja Nathanielsen replaced by Hans Aronsen (August). Andreas Uldum replaced by Michael Rosing |
| 2017 | 12 | 19 | 38.7 | 61.3 | Kalistat Lund replaced by Debora Kleist (April). Iddimanngiiu Bianco replaced by Kelly Berthelsen (December) |
| 2018 | 11 | 20 | 35.5 | 64.5 | Election on 24 April gave 12 women, matching Statistics Greenland. Sara Olsvig replaced by Aqqa Samuelsen (November) |
| 2019 | 12 | 19 | 38.7 | 61.3 | Niels Thomsen replaced by Anna Wangenheim |
| 2020 | 12 | 19 | 38.7 | 61.3 | Laura Táunâjik replaced by Jens Danielsen. Aqqa Samuelsen replaced by Mariane Paviasen |
| 2021 | 10 | 21 | 32.3 | 67.7 | Election on 6 April, matching Statistics Greenland |
| 2022 | 10 | 21 | 32.3 | 67.7 | Replacements within the same sex only |
| 2023 | 10 | 21 | 32.3 | 67.7 | No change in the number of women |

# References

- Beadle, B. (2026). *Smoothing rare-event development indicators in small isolated populations. A Bayesian GAM approach* [unpublished manuscript]. SSRN preprint. [https://doi.org/10.2139/ssrn.6758847](https://doi.org/10.2139/ssrn.6758847)
- Bürkner, P.-C. (2017). *brms: An R Package for Bayesian Multilevel Models Using Stan*. Journal of Statistical Software, 80(1), 1–28. [https://doi.org/10.18637/jss.v080.i01](https://doi.org/10.18637/jss.v080.i01)
- Carpenter, B., Gelman, A., Hoffman, M.D., Lee, D., Goodrich, B., Betancourt, M., Brubaker, M., Guo, J., Li, P., and Riddell, A. (2017). *Stan: A Probabilistic Programming Language*. Journal of Statistical Software, 76(1), 1–32. [https://doi.org/10.18637/jss.v076.i01](https://doi.org/10.18637/jss.v076.i01)
- Folkevalgte.dk (2026). *Inatsisartut. Members by election period*. Retrieved from [https://www.folkevalgte.dk](https://www.folkevalgte.dk)
- Gabry, J., Češnovar, R., Johnson, A., and Bronder, S. (2024). *cmdstanr: R Interface to CmdStan*. R package version 0.8.0. [https://github.com/stan-dev/cmdstanr](https://github.com/stan-dev/cmdstanr)
- Inatsisartut (2007–2017). *Årsberetning [Annual report]*, 2007, 2008, 2010, 2012, and 2014–2017. Nuuk: Landstinget and Inatsisartut. Retrieved from [https://www.inatsisartut.gl](https://www.inatsisartut.gl)
- Inatsisartut (2026). *Members of parliament*. Nuuk: Inatsisartut. Retrieved from [https://ina.gl/en/organization/members-of-parliament](https://ina.gl/en/organization/members-of-parliament)
- R Core Team (2025). *R: A Language and Environment for Statistical Computing*. Vienna: R Foundation for Statistical Computing. [https://www.R-project.org/](https://www.R-project.org/)
- Statistics Greenland (2012). *Deaths by time, district, residence, cause of death and sex, 1983–2010*. StatBank Greenland, archived table BEELD2. [https://bank.stat.gl/BEELD2](https://bank.stat.gl/BEELD2)
- Statistics Greenland (2016). *Grønland i tal. Statistisk årbog 2016 [Greenland in figures. Statistical yearbook 2016]*. Nuuk: Statistics Greenland. [https://www.stat.gl/publ/da/SA/201601/pdf/2016%20statistisk%20%C3%A5rbog.pdf](https://www.stat.gl/publ/da/SA/201601/pdf/2016%20statistisk%20%C3%A5rbog.pdf)
- Statistics Greenland (2020). *Greenland in figures 2020*. Nuuk: Statistics Greenland. [https://stat.gl/publ/en/GF/2020/pdf/Greenland%20in%20Figures%202020.pdf](https://stat.gl/publ/en/GF/2020/pdf/Greenland%20in%20Figures%202020.pdf)
- Statistics Greenland (2022). *Greenland in figures 2022*. Nuuk: Statistics Greenland. [https://stat.gl/publ/en/GF/2022/pdf/Greenland%20in%20Figures%202022.pdf](https://stat.gl/publ/en/GF/2022/pdf/Greenland%20in%20Figures%202022.pdf)
- Statistics Greenland (2023). *Main employment and employment rate for permanent residents by time, municipality, place of residence, gender, age and place of birth*. StatBank Greenland, discontinued table ARXBFB5.
- Statistics Greenland (2026a). *Educational attainment (16–74 years) in pct., 2002–2025*. StatBank Greenland, table UDEISCPROH. [https://bank.stat.gl/UDEISCPROH](https://bank.stat.gl/UDEISCPROH)
- Statistics Greenland (2026b). *Live births by mother's age and cohort*. StatBank Greenland, table BEXFERT. [https://bank.stat.gl/BEXFERT](https://bank.stat.gl/BEXFERT)
- Statistics Greenland (2026c). *Population by age, citizenship, gender and time*. StatBank Greenland, table BEXST6. [https://bank.stat.gl/BEXST6](https://bank.stat.gl/BEXST6)
- Statistics Greenland (2026d). *Main employment and employment rate for permanent residents by time, area, place of residence, gender and age*. StatBank Greenland, table ARXBFB05. [https://bank.stat.gl/ARXBFB05](https://bank.stat.gl/ARXBFB05)
- Statistics Greenland (2026e). *Underlying causes of death (a-list), 2002–2023*. StatBank Greenland, table SUXLDA1A. [https://bank.stat.gl/SUXLDA1A](https://bank.stat.gl/SUXLDA1A)
- UNDP (2025a). *All composite indices and components time series (1990–2023)*. New York: United Nations Development Programme, Human Development Report Office. [https://hdr.undp.org/documentation-and-resources](https://hdr.undp.org/documentation-and-resources)
- UNDP (2025b). *Human development report 2025 technical notes*. New York: United Nations Development Programme, Human Development Report Office. [https://hdr.undp.org/sites/default/files/2025_HDR/HDR25_Technical_Notes.pdf](https://hdr.undp.org/sites/default/files/2025_HDR/HDR25_Technical_Notes.pdf)
- WHO (2025). *Maternal mortality ratio (per 100 000 live births), indicator AC597B1*. Geneva: World Health Organization. Estimates by the UN Maternal Mortality Estimation Inter-Agency Group. [https://data.who.int/indicators/i/C071DCB/AC597B1](https://data.who.int/indicators/i/C071DCB/AC597B1)
- World Bank (2025). *World Bank country and lending groups. Historical classification by income*. File CLASS_hist, version of 1 July 2025. [https://datahelpdesk.worldbank.org/knowledgebase/articles/906519](https://datahelpdesk.worldbank.org/knowledgebase/articles/906519)
- World Bank (2026). *Life expectancy at birth, total (years), indicator SP.DYN.LE00.IN*. World Development Indicators, last updated 13 July 2026. [https://data.worldbank.org/indicator/SP.DYN.LE00.IN](https://data.worldbank.org/indicator/SP.DYN.LE00.IN)
