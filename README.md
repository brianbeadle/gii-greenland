# First estimates of the Gender Inequality Index for Greenland, 2008–2023

Replication material for the Short Communication "First estimates of the Gender Inequality Index for Greenland, 2008–2023", submitted to *Public Health*. This document describes the data, the model specification, and the additional results to which the article refers as "see repository".

## Contents

| File | Description | Source |
| --- | --- | --- |
| `gii_greenland.R` | Reproduces all results in the article and in this document, including the check of the parliamentary seat holders against the annual report lists and the values for Table 1 | — |
| `greenland-births-deaths.csv` | Live births and maternal deaths by year, 1983–2023 | Statistics Greenland (n.d., 2026b, 2026f) |
| `BEXFERT_20260518-130702.csv` | Births by year, used for the adolescent birth rate | Statistics Greenland (2026b) |
| `BEXST6_20260518-131114.csv` | Population by year, used as the denominator of the adolescent birth rate | Statistics Greenland (2026e) |
| `UDXISCPROH_20260519-114256.csv` | Population aged 16–74 by sex and educational attainment, used for tertiary attainment in 2023 | Statistics Greenland (2026a) |
| `ARXBFB5_old_20261209-004249.csv` | Employment rate by sex, 2008–2020, earlier method | Statistics Greenland (2026d) |
| `ARXBFB05_20261209-004249.csv` | Employment rate by sex, 2016–2025, current method | Statistics Greenland (2026c) |
| `greenland-parliament.csv` | Transcription of the annual reports of Inatsisartut (Landstinget before 2009), 2008–2024, with one row per name, list, and page. The lists are members listed on 31 December, members on leave, substitutes, changes of seat holder, corrections where the reports contradict themselves, and the printed seat distributions. The file also gives each seat holder's sex and the page of the photograph it is coded from | Inatsisartut (2009–2025); Landstinget (n.d.) |
| `hdr-data.xlsx` | GII and component indicators for all countries, used for the comparators, the high-income reference group, the check of the implementation, and adolescent birth rates for the alternative priors | UNDP (2025a) |
| `AC597B1_ALL_LATEST.csv` | Maternal mortality estimates, used to calibrate the priors | WHO (2025) |
| `CLASS_hist_2025_07_01.xlsx` | Historical income classifications, used to select the reference states for the priors and the high-income reference group | World Bank (2025) |
| `API_SP.DYN.LE00.IN_*.csv` | Life expectancy at birth, used for the alternative priors | World Bank (n.d.) |

In `greenland-parliament.csv`, AR2010 refers to the annual report of Inatsisartut for 2010, and pages are PDF page numbers.

## Data availability

All data are publicly available. The annual reports of Inatsisartut are listed below by year, and the tables from StatBank Greenland by the matrix code used in the file names. Each source is cited in full under References.

### Annual reports of Inatsisartut

| Year | Report |
| --- | --- |
| 2007 | [Årsberetning 2007](https://inatsisartut.gl/media/ly2mklwr/d-inatsisartut-website-inatsisartutgl-media-7362-2007-aarsberetning-for-landstinget-dk.pdf) |
| 2008 | [Årsberetning 2008](https://inatsisartut.gl/media/mvteznd5/d-inatsisartut-website-inatsisartutgl-media-7370-labu_aarsberetning_2008_dk.pdf) |
| 2009 | [Årsberetning 2009](https://inatsisartut.gl/media/amkcbr4v/d-inatsisartut-website-inatsisartutgl-media-204984-2009-aarsberetning-for-inatsisartut-dk.pdf) |
| 2010 | [Årsberetning 2010](https://inatsisartut.gl/media/xynftrgb/d-inatsisartut-website-inatsisartutgl-media-8863-2010-aarsberetning-for-inatsisartut-dk.pdf) |
| 2011 | [Årsberetning 2011](https://inatsisartut.gl/media/0bnaqm32/d-inatsisartut-website-inatsisartutgl-media-14139-2011-aarsberetning-for-inatsisartut-dk.pdf) |
| 2012 | [Årsberetning 2012](https://inatsisartut.gl/media/ylqpvxdu/d-inatsisartut-website-inatsisartutgl-media-17307-2012-aarsberetning-for-inatsisartut-web-da.pdf) |
| 2013 | [Årsberetning 2013](https://inatsisartut.gl/media/swkjcwtj/d-inatsisartut-website-inatsisartutgl-media-27360-2013-aarsberetning-for-inatsisartut-da.pdf) |
| 2014 | [Årsberetning 2014](https://inatsisartut.gl/media/kb2buq31/d-inatsisartut-website-inatsisartutgl-media-31312-2014-aarsberetning-for-inatsisartut-da.pdf) |
| 2015 | [Årsberetning 2015](https://inatsisartut.gl/media/yhidu3pv/d-inatsisartut-website-inatsisartutgl-media-35057-2015-aarsberetning-for-inatsisartut-da-web.pdf) |
| 2016 | [Årsberetning 2016](https://inatsisartut.gl/media/ymldea4p/2016-aarsberetning-for-inatsisartut-da-web.pdf) |
| 2017 | [Årsberetning 2017](https://inatsisartut.gl/media/vroblr3t/v-produkter-2017-aarsberetning-for-inatsisartut-da.pdf) |
| 2018 | [Årsberetning 2018](https://inatsisartut.gl/media/uq5cq5mk/2018-aarsberetning-for-inatsisartut-web-da.pdf) |
| 2019 | [Årsberetning 2019](https://inatsisartut.gl/media/cqnhgfza/2019_aarsberetning_da.pdf) |
| 2020 | [Årsberetning 2020](https://inatsisartut.gl/media/5j0j4klh/2020_aarsberetning_for_inatsisartut_da.pdf) |
| 2021 | [Årsberetning 2021](https://inatsisartut.gl/media/ptbes5fg/2021_aarsberetning_for_inatsisartut_da.pdf) |
| 2022 | [Årsberetning 2022](https://inatsisartut.gl/media/sp0mzrgp/2022_aarsberetning_for_inatsisartut_da_low.pdf) |
| 2023 | [Årsberetning 2023](https://inatsisartut.gl/media/szbpkin0/2023_aarsberetning_for_inatsisartut_da_low.pdf) |
| 2024 | [Årsberetning 2024](https://inatsisartut.gl/media/tdzb5so3/2024_aarsberetning_for_inatsisartut_da_low.pdf) |

### StatBank Greenland

| Matrix | Table | Location | Retrieved |
| --- | --- | --- | --- |
| BEXFERT | Live births by mothers age and cohort [BEEFERT] | [bank.stat.gl/BEEFERT](https://bank.stat.gl/BEEFERT) | 18 May 2026 |
| BEXST6 | Population by citizenship [BEEST6] | [bank.stat.gl/BEEST6](https://bank.stat.gl/BEEST6) | 18 May 2026 |
| BEXLD2 | Deaths by time, district, residence, cause of death and sex [BEELD2] (discontinued) | [StatBank archive, population](https://bank.stat.gl/pxweb/en/Greenland/Greenland__BE__BE99/) | Not recorded |
| SUXLDA1A | Underlying causes of death (a-list) [SUELDA1A] | [bank.stat.gl/SUELDA1A](https://bank.stat.gl/SUELDA1A) | 8 September 2026 |
| UDXISCPROH | Educational attainment (16–74 years) by level of education and sex | [bank.stat.gl](https://bank.stat.gl) (Education, Educational attainment) | 19 May 2026 |
| ARXBFB5 | Main employment and employment rate for permanent residents by time, district, place of residence and gender, 2008–2020 (discontinued; no longer listed in StatBank, record at Arctic Statistics) | [Arctic Statistics, table 16690](https://www.arcticstat.org/research/details/16690) | 9 December 2026 |
| ARXBFB05 | Main employment and employment rate for permanent residents by time, area, place of residence, gender and age [AREBFB05] | [StatBank, employment](https://bank.stat.gl/pxweb/en/Greenland/Greenland__AR__AR30/) | 9 December 2026 |

## Reproducing the results

Set the working directory at the top of `gii_greenland.R` to the folder containing the data files and run the script. It prints all results to the console. It stops with an error if the parliament data fail the checks described under Methods.

Results were produced on Windows 11 with R 4.4.2, brms 2.22.0, cmdstanr 0.9.0.9000, and CmdStan 2.39.0, together with tidyverse, readxl, and countrycode. The script ends by printing the CmdStan version and `sessionInfo()`.

## Guide to the article

| Article section | Content | Location |
| --- | --- | --- |
| 2.1 Study design and data sources | Indicators, definitions, and sources | Data; Table R1 |
| 2.1 Study design and data sources | Employment series linked across the change of method | Data |
| 2.1 Study design and data sources | Parliamentary seats on 31 December | Data; Methods; Table R5 |
| 2.1 Study design and data sources | High-income reference group | Data |
| 2.2 Maternal mortality ratio | Model, priors, and convergence | Methods |
| 2.3 Statistical analysis | Agreement with UNDP's published values | Methods; Table R2 |
| 3 Results; Table 1, panel A | Annual GII, components, Arctic maximum, and high-income median and rank, 2008–2023 | Printed by the script as `table1_annual` |
| 3 Results | Years in which the lower bound of Greenland's CI exceeds every Arctic comparator | Printed as `years_credible` |
| 3 Results; Table 1 | Ranks, medians, and interquartile ranges in the high-income reference group | Printed as `ref_rank`, `table1`, and `ref_iqr` |
| 3 Results | GII with the MMR held at its 2008 level | Table R4 |
| 4 Discussion | GII with parity in employment and parliament | Table R4 |
| 4.1 Limitations | Sensitivity to the MMR prior | Table R3 |
| 4.1 Limitations | MMR threshold and posterior probability of a rise | Table R4 |
| 4.1 Limitations | Tertiary attainment | Data |

## Data

- The indicators for Greenland and their sources are listed in Table R1. Two indicators depart from UNDP's definitions because matching series are not available for Greenland. Educational attainment is the share of the population aged 16–74 with at least lower secondary education (ISCED level 2), whereas UNDP uses the share of adults aged 25 and older with at least some secondary education. Labor market participation is the employment rate of permanent residents aged 15 and older, whereas UNDP uses the labor force participation rate. These are the closest consistent alternatives available.
- Statistics Greenland changed its method for the employment rate in 2016. The earlier series covers 2008–2020 in whole percentages and the current series starts in 2016 with higher rates for the same population. The two are linked by the mean ratio of the current to the earlier rate over the five overlapping years 2016–2020, separately for each sex (1.08 for women and 1.03 for men) (Statistics Greenland, 2026c, 2026d). The values for 2008–2015 are the earlier rates multiplied by these factors, and the values from 2016 onward are the current rates.
- Women's parliamentary representation is reported officially only for election years, and a single replacement changes the female share by 3.2 percentage points in a parliament of 31 seats. The indicator is therefore the share of women among the members holding a seat on 31 December of each year, derived from the annual reports of Inatsisartut (Inatsisartut, 2009–2025; Landstinget, n.d.) as described under Methods.
- The attainment table's lowest category combines all levels up to and including lower secondary education, so it cannot distinguish individuals below lower secondary education (Statistics Greenland, 2026a). Educational attainment as defined here is therefore assigned the value 100% for both sexes in every year, which imposes parity in this component. Monitoring this dimension requires attainment data that distinguish these levels. Tertiary attainment favors women, at 18% against 10% for men in 2023 (computed from `tertiary_2023`).
- The comparators are the eight member states of the Arctic Council (Canada, Denmark, Finland, Iceland, Norway, the Russian Federation, Sweden, and the United States). Their GII and component indicators are UNDP's published values (UNDP, 2025a). Their MMRs are model-based estimates rather than raw annual ratios, so both sides of the comparison rest on smoothed series. Each comparator's values are national averages, dominated by populations outside the Arctic.
- Five of the comparators are among the most equal countries in the world, so Greenland is also compared with a reference group of high-income countries. The group consists of the 52 countries that the World Bank classified as high income for 2023 (World Bank, 2025) and for which UNDP published a GII in both 2008 and 2023. The classification for a data year is taken from the World Bank's classification issued in the following year, as for the prior states. Holding the group fixed means that changes in its median between 2008 and 2023 reflect changes in the same countries rather than changes in coverage. The World Bank classified Greenland as high income in every year from 2008 to 2023 (World Bank, 2025) (printed as `greenland_income`). Ranks run from 1 (lowest GII, MMR, and ABR, and highest female share of seats) to 53, including Greenland. Ranks are not computed for education and employment, where Greenland's indicators are defined differently.
- Greenland's vital registration recorded 11 maternal deaths among 39,180 live births between 1983 and 2023 (Statistics Greenland, n.d., 2026b, 2026f).

## Methods

**Index.** The GII is computed following UNDP's technical notes (UNDP, 2025b). The index measures the loss in achievement across reproductive health, empowerment, and the labor market that results from differences between women and men, relative to a reference standard in which both sexes achieve equally. As in the official calculation, the MMR is bounded between 10 and 1,000 and all other indicators have a floor of 0.1%. The index is unchanged when the figures for both sexes in a dimension are rescaled by a common factor, so the two substituted indicators affect it only through the ratio of female to male achievement.

**Agreement with UNDP's published values.** The same code is applied to UNDP's component data (UNDP, 2025a), and the output is compared with the index that UNDP reports (Table R2). Differences between Greenland and the comparators therefore reflect the underlying indicators rather than the calculation. This check confirms the calculation, but not that the two substituted indicators measure what UNDP's indicators measure.

**Parliamentary seats.** UNDP takes this indicator from SDG indicator 5.5.1a (United Nations, 2026), which counts the parliamentary mandates held by women. In Greenland the mandate is personal. A member keeps it while on leave, for example while serving in Naalakkersuisut, and keeps it after changing party. A substitute takes part in the work of Inatsisartut during the leave and steps down when the member returns. A seat passes to a new holder only when a member gives up the mandate or dies, and the successor is the next candidate on the same party list. The count therefore includes members on leave and excludes temporary substitutes.

The seat holders are reconstructed from the annual reports of Inatsisartut (Inatsisartut, 2009–2025; Landstinget, n.d.). Each report lists the members on 31 December, the members on leave and their substitutes, the members who left during the year, and the distribution of seats by party. The year-end lists cannot be counted directly, because they show who sits in the chamber and so include substitutes and leave out members on leave. The verification therefore separates what the reports print from the rule applied to it. `greenland-parliament.csv` transcribes the lists, one row per name and page, so that each row can be checked against a single page. The script then derives the seat holders in each year from that year's report as the members listed on 31 December, plus the members on leave, minus the substitutes.

The reports contradict themselves in a few places, and each departure from a printed list is recorded as a correction with its evidence (26 rows). Most concern members of Naalakkersuisut missing from the leave tables, such as five members on leave in 2017 who appear on leave in the 2018 report without any recorded departure. Others concern substitutes listed as on leave, such as Nikkulaat Jeremiassen in 2018 and Agathe Fontain in 2023, and members listed as substitutes, such as Hans Peter Poulsen in 2022 and Karl Tobiassen in 2023. No succession is named in the reports, so each is identified from the dates on which the successor's status changes. For example, Stine Egede left on 26 September 2023, the day on which Hans Aronsen's leave began with Mariia Simonsen as his substitute.

The script tests that every year has 31 different seat holders and that each year-end list equals the previous year's list with that year's recorded changes applied, which compares the year-end lists with the departure tables in the same reports in ten pairs of years. It also compares the party totals with the printed seat distributions (printed as `check_mandates`). These agree in every year except where a substitute changed party, since the reports count Anders Olsen under Siumut in 2010–2012 and Knud Mathiassen as independent in 2023, although both sat as substitutes for Inuit Ataqatigiit. Sex is coded from the photographs in the reports, and the file gives the report and page for each person. The one seat holder never pictured, Vittus Qujaukitsoq, was on leave throughout and is coded from his biography. Table R5 lists the changes behind each year's count, and the GII changes by 0.004 to 0.006 for one woman more or fewer (printed by the script as `parliament_pm1`).

**MMR model.** The MMR is estimated with the Bayesian generalized additive model of Author (2026). Each observed annual ratio is treated as a noisy measurement of a smooth trajectory, modeled as a thin-plate regression spline in calendar year with basis dimension 10. The sampling error of each observation enters as a known standard error, calculated from the rate pooled over the whole series (with 3/8 added to the total number of deaths) and from that year's births. This pooled construction is necessary because an error term based on each year's own count would assign the greatest precision to exactly the years in which no deaths occur. A residual standard deviation absorbs any additional variation. In brms, the model is `mmr | se(obs_se, sigma = TRUE) ~ s(year, bs = "tp", k = 10)` with a Gaussian likelihood.

**Priors.** The priors for the intercept and the residual standard deviation are calibrated on WHO estimates (WHO, 2025) for small states that either depend on a larger neighboring health system for specialized care or are geographically isolated, two conditions that Greenland shares. Thirteen states meet these conditions (Andorra, Antigua and Barbuda, the Bahamas, Barbados, Brunei Darussalam, Cyprus, Iceland, Malta, Monaco, Nauru, Palau, San Marino, and Seychelles). Of these, the reference states are those that the World Bank classified as high income in every year in which it classified them (World Bank, 2025), from the start of its historical classifications in 1988 through 2024, and that have at least 20 years of WHO estimates. Six states meet these criteria (Andorra, the Bahamas, Brunei Darussalam, Iceland, Monaco, and San Marino). The intercept prior is a Student-*t* distribution with three degrees of freedom, centered at the median of their mean MMRs (13.25), with a scale equal to the standard deviation of their mean MMRs divided by the square root of three (15.61). The residual prior is a half-*t* distribution with three degrees of freedom and a scale equal to their average within-country standard deviation (9.41). The standard deviation of the spline has a half-normal(0, 20) prior.

**Sensitivity to the prior.** Because the choice of reference group mainly affects the level of the MMR, the model is also estimated with a vague prior (Student-*t* scales of 100 for the intercept and 50 for the residual standard deviation) and with priors calibrated on the five, eight, and twelve countries closest to Greenland in life expectancy and adolescent birth rate (World Bank, n.d.; UNDP, 2025a) (Table R3). Closeness is the Euclidean distance between standardized means over 2008–2023 of life expectancy and the logarithm of the adolescent birth rate, using countries with at least eight years of data.

**Estimation.** The model is fitted to the full registration history from 1983 to 2023 so that the study period does not sit at the edge of the spline. Four chains of 2,000 iterations, of which 1,000 are warm-up, were run with `adapt_delta = 0.99`, `max_treedepth = 12`, and seed 44. The main model produced no divergent transitions and a maximum R-hat of 1.003. The posterior mean for each year enters the index, so Greenland's GII is computed from the posterior mean MMR rather than averaged over draws. The 10th and 90th percentiles of the draws give the 80% credible intervals reported for the MMR. Because the GII rises monotonically with the MMR when the other indicators are fixed, evaluating it at these two values gives the 10th and 90th percentiles of its posterior distribution. All other indicators are treated as observed without error, so the intervals reflect uncertainty in the MMR alone.

## Tables

### Table R1. Indicators and data sources for Greenland

| Dimension | Indicator | UNDP definition | Source |
| --- | --- | --- | --- |
| Health | Maternal mortality ratio per 100,000 live births | Same | Statistics Greenland (n.d., 2026b, 2026f) |
| Health | Births per 1,000 women aged 15–19 | Same | Statistics Greenland (2026b, 2026e) |
| Empowerment | Female share of parliamentary seats on 31 December | Same | Inatsisartut (2009–2025); Landstinget (n.d.) |
| Empowerment | Share aged 16–74 with at least lower secondary education | Share aged 25 and older with at least some secondary education | Statistics Greenland (2026a) |
| Labor market | Employment rate, ages 15 and older | Labor force participation rate | Statistics Greenland (2026c, 2026d) |

### Table R2. Agreement with UNDP's published GII

| Comparison | Units | Mean absolute deviation | Maximum deviation |
| --- | ---: | ---: | ---: |
| All countries with complete indicators, 2022 | 172 countries | 0.0002 | 0.0005 |
| Eight comparators, 2008–2023 | 128 country-years | 0.0003 | 0.0005 |

Source: author's calculations from UNDP (2025a).

### Table R3. Sensitivity to the MMR prior

| Prior | MMR, 2023 (80% CI) | GII, 2023 |
| --- | ---: | ---: |
| Main specification (six small high-income states) | 41.5 (17.4–65.4) | 0.264 |
| Vague prior | 45.9 (20.5–71.8) | 0.272 |
| Five closest countries | 50.8 (24.6–77.2) | 0.279 |
| Eight closest countries | 48.3 (22.9–73.7) | 0.275 |
| Twelve closest countries | 49.2 (23.1–74.8) | 0.277 |

The five closest countries are Dominica, Kyrgyzstan, Saint Kitts and Nevis, Samoa, and Tajikistan. The eight closest add Indonesia, Jamaica, and the Syrian Arab Republic, and the twelve closest add Azerbaijan, Egypt, the Philippines, and Trinidad and Tobago. The alternative priors give a 2023 MMR between 45.9 and 50.8 and a GII between 0.272 and 0.279, so the main specification produces the smallest disadvantage for Greenland among those tested. The lowest lower bound of the 80% credible interval for the 2023 MMR across all specifications is 17.4.

### Table R4. Counterfactuals and thresholds

| Quantity | Value |
| --- | ---: |
| GII, 2023 | 0.264 |
| GII, 2023, with the MMR held at its 2008 level | 0.235 |
| GII, 2023, with complete parity in employment and parliamentary representation | 0.234 |
| Next highest GII among the comparators, 2023 (Russian Federation and United States) | 0.169 |
| Median GII of the high-income reference group, 2023 | 0.078 |
| MMR below which Greenland's 2023 GII would fall to 0.169 | 11.9 |
| Posterior probability that the MMR was higher in 2023 than in 2008 | 0.815 (Monte Carlo standard error 0.006) |

### Table R5. Women holding a seat in Inatsisartut on 31 December, and the changes behind each count

| Year | Women (of 31) | Changes during the year |
| --- | --- | --- |
| 2008 | 12 | Ellen Christoffersen to Kristian Jeremiassen (−1) and Thomas Kristensen to Emilie Olsen (+1). Also Lene Knüppel to Ane Marie Schmidt Hansen, Jørgen Wæver Johansen to Otto Jeremiassen, and the seat of Agnethe Davidsen (died November 2007) to Isak Davidsen |
| 2009 | 12 | Election on 2 June |
| 2010 | 12 | None |
| 2011 | 12 | None. Niels Thomsen to Jørgen-Ole Nyboe Nielsen |
| 2012 | 12 | None |
| 2013 | 11 | Election on 12 March |
| 2014 | 14 | Election on 28 November |
| 2015 | 13 | Juliane Henningsen to Hans Aronsen (−1) |
| 2016 | 12 | Naaja Nathanielsen to Múte B. Egede (−1). Also Andreas Uldum to Michael Rosing |
| 2017 | 12 | Kalistat Lund to Debora Kleist (+1) and Iddimanngiiu Bianco to Kelly Berthelsen (−1) |
| 2018 | 11 | Election on 24 April (12 women). Sara Olsvig to Aqqa Samuelsen (−1) |
| 2019 | 12 | Niels Thomsen to Anna Wangenheim (+1). Also Randi V. Evaldsen to Simigaq Heilmann and Simon Simonsen to Jess Svane |
| 2020 | 12 | Laura T. Uitsatikitseq to Jens Danielsen (−1) and Aqqa Samuelsen to Mariane Paviasen (+1) |
| 2021 | 10 | Election on 6 April. Qarsoq Høegh-Dam gave up her seat on 23 April and was succeeded by a man (−1) |
| 2022 | 10 | None. Sofia Geisler to Mikivsuk Thomassen and Aslak W. Jensen to Hans Peter Poulsen |
| 2023 | 9 | Stine Egede to Hans Aronsen (−1) |

Source: Inatsisartut (2009–2025) and Landstinget (n.d.).

## References

Author (2026). Details omitted for double-anonymized review.

Inatsisartut (2009). *Landstingets årsberetning 2008* [Annual report of Landstinget 2008]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/mvteznd5/d-inatsisartut-website-inatsisartutgl-media-7370-labu\_aarsberetning\_2008\_dk.pdf](https://inatsisartut.gl/media/mvteznd5/d-inatsisartut-website-inatsisartutgl-media-7370-labu_aarsberetning_2008_dk.pdf)

Inatsisartut (2010). *Årsberetningen for Inatsisartut 2009* [Annual report of Inatsisartut 2009]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/amkcbr4v/d-inatsisartut-website-inatsisartutgl-media-204984-2009-aarsberetning-for-inatsisartut-dk.pdf](https://inatsisartut.gl/media/amkcbr4v/d-inatsisartut-website-inatsisartutgl-media-204984-2009-aarsberetning-for-inatsisartut-dk.pdf)

Inatsisartut (2011). *Årsberetningen for Inatsisartut 2010* [Annual report of Inatsisartut 2010]. Bureau for Inatsisartut, Nuuk. The publication note reads April 2010, but the foreword is dated April 2011. [inatsisartut.gl/media/xynftrgb/d-inatsisartut-website-inatsisartutgl-media-8863-2010-aarsberetning-for-inatsisartut-dk.pdf](https://inatsisartut.gl/media/xynftrgb/d-inatsisartut-website-inatsisartutgl-media-8863-2010-aarsberetning-for-inatsisartut-dk.pdf)

Inatsisartut (2012). *Årsberetningen for Inatsisartut 2011* [Annual report of Inatsisartut 2011]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/0bnaqm32/d-inatsisartut-website-inatsisartutgl-media-14139-2011-aarsberetning-for-inatsisartut-dk.pdf](https://inatsisartut.gl/media/0bnaqm32/d-inatsisartut-website-inatsisartutgl-media-14139-2011-aarsberetning-for-inatsisartut-dk.pdf)

Inatsisartut (2013). *Årsberetning for Inatsisartut 2012* [Annual report of Inatsisartut 2012]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/ylqpvxdu/d-inatsisartut-website-inatsisartutgl-media-17307-2012-aarsberetning-for-inatsisartut-web-da.pdf](https://inatsisartut.gl/media/ylqpvxdu/d-inatsisartut-website-inatsisartutgl-media-17307-2012-aarsberetning-for-inatsisartut-web-da.pdf)

Inatsisartut (2014). *Årsberetning for Inatsisartut 2013* [Annual report of Inatsisartut 2013]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/swkjcwtj/d-inatsisartut-website-inatsisartutgl-media-27360-2013-aarsberetning-for-inatsisartut-da.pdf](https://inatsisartut.gl/media/swkjcwtj/d-inatsisartut-website-inatsisartutgl-media-27360-2013-aarsberetning-for-inatsisartut-da.pdf)

Inatsisartut (2015). *Årsberetning for Inatsisartut 2014* [Annual report of Inatsisartut 2014]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/kb2buq31/d-inatsisartut-website-inatsisartutgl-media-31312-2014-aarsberetning-for-inatsisartut-da.pdf](https://inatsisartut.gl/media/kb2buq31/d-inatsisartut-website-inatsisartutgl-media-31312-2014-aarsberetning-for-inatsisartut-da.pdf)

Inatsisartut (2016). *Årsberetning for Inatsisartut 2015* [Annual report of Inatsisartut 2015]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/yhidu3pv/d-inatsisartut-website-inatsisartutgl-media-35057-2015-aarsberetning-for-inatsisartut-da-web.pdf](https://inatsisartut.gl/media/yhidu3pv/d-inatsisartut-website-inatsisartutgl-media-35057-2015-aarsberetning-for-inatsisartut-da-web.pdf)

Inatsisartut (2017). *Årsberetning for Inatsisartut 2016* [Annual report of Inatsisartut 2016]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/ymldea4p/2016-aarsberetning-for-inatsisartut-da-web.pdf](https://inatsisartut.gl/media/ymldea4p/2016-aarsberetning-for-inatsisartut-da-web.pdf)

Inatsisartut (2018). *Årsberetning for Inatsisartut 2017* [Annual report of Inatsisartut 2017]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/vroblr3t/v-produkter-2017-aarsberetning-for-inatsisartut-da.pdf](https://inatsisartut.gl/media/vroblr3t/v-produkter-2017-aarsberetning-for-inatsisartut-da.pdf)

Inatsisartut (2019). *Årsberetning for Inatsisartut 2018* [Annual report of Inatsisartut 2018]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/uq5cq5mk/2018-aarsberetning-for-inatsisartut-web-da.pdf](https://inatsisartut.gl/media/uq5cq5mk/2018-aarsberetning-for-inatsisartut-web-da.pdf)

Inatsisartut (2020). *Årsberetning for Inatsisartut 2019* [Annual report of Inatsisartut 2019]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/cqnhgfza/2019\_aarsberetning\_da.pdf](https://inatsisartut.gl/media/cqnhgfza/2019_aarsberetning_da.pdf)

Inatsisartut (2021). *Årsberetning for Inatsisartut 2020* [Annual report of Inatsisartut 2020]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/5j0j4klh/2020\_aarsberetning\_for\_inatsisartut\_da.pdf](https://inatsisartut.gl/media/5j0j4klh/2020_aarsberetning_for_inatsisartut_da.pdf)

Inatsisartut (2022). *Årsberetning for Inatsisartut 2021* [Annual report of Inatsisartut 2021]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/ptbes5fg/2021\_aarsberetning\_for\_inatsisartut\_da.pdf](https://inatsisartut.gl/media/ptbes5fg/2021_aarsberetning_for_inatsisartut_da.pdf)

Inatsisartut (2023). *Årsberetning for Inatsisartut 2022* [Annual report of Inatsisartut 2022]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/sp0mzrgp/2022\_aarsberetning\_for\_inatsisartut\_da\_low.pdf](https://inatsisartut.gl/media/sp0mzrgp/2022_aarsberetning_for_inatsisartut_da_low.pdf)

Inatsisartut (2024). *Årsberetning for Inatsisartut 2023* [Annual report of Inatsisartut 2023]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/szbpkin0/2023\_aarsberetning\_for\_inatsisartut\_da\_low.pdf](https://inatsisartut.gl/media/szbpkin0/2023_aarsberetning_for_inatsisartut_da_low.pdf)

Inatsisartut (2025). *Årsberetning for Inatsisartut 2024* [Annual report of Inatsisartut 2024]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/tdzb5so3/2024\_aarsberetning\_for\_inatsisartut\_da\_low.pdf](https://inatsisartut.gl/media/tdzb5so3/2024_aarsberetning_for_inatsisartut_da_low.pdf)

Landstinget (n.d.). *Landstingets årsberetning 2007* [Annual report of Landstinget 2007]. Nuuk. [inatsisartut.gl/media/ly2mklwr/d-inatsisartut-website-inatsisartutgl-media-7362-2007-aarsberetning-for-landstinget-dk.pdf](https://inatsisartut.gl/media/ly2mklwr/d-inatsisartut-website-inatsisartutgl-media-7362-2007-aarsberetning-for-landstinget-dk.pdf)

Statistics Greenland (n.d.). *Deaths by time, district, residence, cause of death and sex* [Data set, matrix BEXLD2, table BEELD2, discontinued]. StatBank Greenland. [bank.stat.gl/pxweb/en/Greenland/Greenland\_\_BE\_\_BE99/](https://bank.stat.gl/pxweb/en/Greenland/Greenland__BE__BE99/)

Statistics Greenland (2026a). *Educational attainment (16–74 years) by level of education and sex* [Data set, matrix UDXISCPROH]. StatBank Greenland. [bank.stat.gl](https://bank.stat.gl) (Education, Educational attainment) (retrieved 19 May 2026).

Statistics Greenland (2026b). *Live births by mothers age and cohort* [Data set, matrix BEXFERT, table BEEFERT]. StatBank Greenland. [bank.stat.gl/BEEFERT](https://bank.stat.gl/BEEFERT) (retrieved 18 May 2026).

Statistics Greenland (2026c). *Main employment and employment rate for permanent residents by time, area, place of residence, gender and age* [Data set, matrix ARXBFB05, table AREBFB05]. StatBank Greenland. [bank.stat.gl/pxweb/en/Greenland/Greenland\_\_AR\_\_AR30/](https://bank.stat.gl/pxweb/en/Greenland/Greenland__AR__AR30/) (retrieved 9 December 2026).

Statistics Greenland (2026d). *Main employment and employment rate for permanent residents by time, district, place of residence and gender, 2008–2020* [Data set, matrix ARXBFB5, discontinued]. Arctic Statistics. [www.arcticstat.org/research/details/16690](https://www.arcticstat.org/research/details/16690) (retrieved 9 December 2026).

Statistics Greenland (2026e). *Population by citizenship* [Data set, matrix BEXST6, table BEEST6]. StatBank Greenland. [bank.stat.gl/BEEST6](https://bank.stat.gl/BEEST6) (retrieved 18 May 2026).

Statistics Greenland (2026f). *Underlying causes of death (a-list)* [Data set, matrix SUXLDA1A, table SUELDA1A]. StatBank Greenland. [bank.stat.gl/SUELDA1A](https://bank.stat.gl/SUELDA1A) (retrieved 8 September 2026).

UNDP (2025a). Human Development Report 2025: Gender Inequality Index and component indicators, 2008–2023. Human Development Data Center [data set]. [hdr.undp.org/data-center](https://hdr.undp.org/data-center) (retrieved 19 May 2026).

UNDP (2025b). Human Development Report 2025: Technical notes. Human Development Report Office. [hdr.undp.org/sites/default/files/2025\_HDR/HDR25\_Technical\_Notes.pdf](https://hdr.undp.org/sites/default/files/2025_HDR/HDR25_Technical_Notes.pdf)

United Nations (2026). Global indicator framework for the Sustainable Development Goals and targets of the 2030 Agenda for Sustainable Development (E/CN.3/2026/12, Annex I). United Nations Statistics Division. [unstats.un.org/sdgs/indicators/Global-Indicator-Framework-after-2026-refinement\_Eng.pdf](https://unstats.un.org/sdgs/indicators/Global-Indicator-Framework-after-2026-refinement_Eng.pdf)

WHO (2025). Maternal mortality ratio (per 100 000 live births) [Indicator AC597B1]. Estimates by the UN Maternal Mortality Estimation Inter-agency Group, last updated 10 April 2025. [data.who.int/indicators/i/C071DCB/AC597B1](https://data.who.int/indicators/i/C071DCB/AC597B1) (retrieved 25 March 2026).

World Bank (n.d.). Life expectancy at birth, total (years) [SP.DYN.LE00.IN]. World Development Indicators. [data.worldbank.org/indicator/SP.DYN.LE00.IN](https://data.worldbank.org/indicator/SP.DYN.LE00.IN)

World Bank (2025). Historical classification by income (CLASS_hist, release of 1 July 2025). [datahelpdesk.worldbank.org/knowledgebase/articles/378833-how-are-the-income-group-thresholds-determined](https://datahelpdesk.worldbank.org/knowledgebase/articles/378833-how-are-the-income-group-thresholds-determined)