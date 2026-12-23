# First estimates of the Gender Inequality Index for Greenland, 2008–2023

Replication material for the Short Communication "First estimates of the Gender Inequality Index for Greenland, 2008–2023", submitted to *Public Health*. This document describes the data, the model specification, and the additional results to which the article refers as "see repository".

## Contents

| File | Description | Source |
| --- | --- | --- |
| `gii_greenland.R` | Reproduces all results in the article and in this document, including the check of the parliamentary seat holders against the annual report lists and the values for Table 1 | — |
| `greenland-births-deaths.csv` | Live births and maternal deaths by year, 1983–2023 | Statistics Greenland (n.d., 2026b, 2026f) |
| `BEXFERT_20260518-130702.csv` | Births by year, used for the adolescent birth rate | Statistics Greenland (2026b) |
| `BEXST6_20260518-131114.csv` | Population by year, used as the denominator of the adolescent birth rate | Statistics Greenland (2026e) |
| `UDXISCPROH_20260519-114256.csv` | Population aged 16–74 by sex and educational attainment, documenting that the table does not distinguish levels below lower secondary education (not read by the script) | Statistics Greenland (2026a) |
| `ARXBFB5_old_20261209-004249.csv` | Employment rate by sex, 2008–2020, earlier method | Statistics Greenland (2026d) |
| `ARXBFB05_20261209-004249.csv` | Employment rate by sex, 2016–2025, current method | Statistics Greenland (2026c) |
| `greenland-parliament.csv` | Transcription of the annual reports of Inatsisartut (Landstinget before 2009), 2008–2024, with one row per name, list, and page. The lists are members listed on December 31, members on leave, substitutes, changes of seat holder, corrections where the reports contradict themselves, and the printed seat distributions. The file also gives each seat holder's sex and the page of the photograph it is coded from | Inatsisartut (2009–2024, 2025a); Landstinget (n.d.) |
| `hdr-data.xlsx` | GII and component indicators for all countries, used for the Arctic Council states, the high-income reference group, the check of the implementation, and adolescent birth rates for the alternative priors | UNDP (2025a) |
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
| 2 Methods, paragraph 1 | Arctic Council states and the high-income reference group | Data |
| 2 Methods, paragraph 2 | Indicators, definitions, and sources | Data; Table R1 |
| 2 Methods, paragraph 2 | Employment series linked across the change of method | Data |
| 2 Methods, paragraph 2 | Parliamentary seats on December 31 | Data; Methods; Table R5 |
| 2 Methods, paragraph 3 | Maternal deaths and live births, 2008–2023 | Data (printed as `registered_study`) |
| 2 Methods, paragraphs 3–4 | MMR model, priors, convergence, and sensitivity to the prior | Methods; Table R3 |
| 2 Methods, paragraph 5 | Equations of the GII and agreement with the UNDP's published values | Methods; Table R2 |
| 3 Results; Table 1, panel A | Annual GII, components, Arctic maximum, and high-income median and rank, 2008–2023 | Printed by the script as `table1_annual` |
| 3 Results | Years in which the lower bound of Greenland's CI exceeds the value of every Arctic Council state | Printed as `years_credible` |
| 3 Results; Table 1 | Ranks, medians, and interquartile ranges in the high-income reference group | Printed as `ref_rank`, `table1`, and `ref_iqr` |
| 3 Results | GII with the MMR held at its 2008 level, and posterior probability of a rise in the MMR | Table R4 |
| 3 Results | Women holding a seat, 2008–2023 | Table R5 |
| 4 Discussion | GII with parity in employment and parliament | Table R4 |
| 5 Limitations | MMR threshold | Table R4 |

## Data

- The indicators for Greenland and their sources are listed in Table R1. Two indicators depart from the UNDP's definitions because matching series are not available for Greenland. Educational attainment is the share of the population aged 16–74 that has completed at least lower secondary education (Statistics Greenland, 2026a). The UNDP's indicator also sets the threshold at the secondary level, but counts those aged 25 and older who have reached it, not necessarily completed it (UNDP, 2025c). Labor market participation is the employment rate of permanent residents aged 15 and older, whereas the UNDP uses the labor force participation rate. These are the closest consistent alternatives available.
- Statistics Greenland changed its method for the employment rate in 2016. The earlier series covers 2008–2020 in whole percentages and the current series starts in 2016 with higher rates for the same population. The two are linked by the mean ratio of the current to the earlier rate over the five overlapping years 2016–2020, separately for each sex (1.08 for women and 1.03 for men) (Statistics Greenland, 2026c, 2026d). The values for 2008–2015 are the earlier rates multiplied by these factors, and the values from 2016 onward are the current rates.
- Women's parliamentary representation is reported officially only for election years, and a single replacement changes the female share by 3.2 percentage points in a parliament of 31 seats. The indicator is therefore the share of women among the members holding a seat on December 31 of each year, derived from the annual reports of Inatsisartut (Inatsisartut, 2009–2024, 2025a; Landstinget, n.d.) as described under Methods.
- Compulsory education in Greenland lasts ten years, from ages 6 to 16, and the folkeskole's oldest stage covers grades 8–10 (Nordisk Samarbejde, n.d.). Since the UNDP counts everyone who has reached a secondary level, completed or not, all cohorts schooled under the 1978 act on the folkeskole, which set nine years of compulsory education, have reached lower secondary education (Folketinget, 1978b). Before that act, the folkeskole consisted of a seven-year main school that could be continued with grades 8–10 (Folketinget, 1978a), so some of the oldest residents may not have reached lower secondary education.
- Statistics Greenland assumes that residents aged 16 and older without other education records have completed the tenth grade of the folkeskole, the lowest level in its attainment tables (Statistics Greenland, 2025, p. 8). The data therefore record no one below lower secondary education, so the indicator equals 100% for both sexes in every year, which imposes parity in this component.
- The first reference group is the eight member states of the Arctic Council (Canada, Denmark, Finland, Iceland, Norway, the Russian Federation, Sweden, and the United States). Their GII and component indicators are the UNDP's published values (UNDP, 2025a). Their MMRs are estimates by WHO and other UN agencies (UNDP, 2025b) rather than raw annual ratios. Their values are national averages, dominated by populations outside the Arctic.
- Five of the eight ranked among the seven countries with the lowest GII worldwide in 2023 (UNDP, 2025a), so Greenland is also compared with a reference group of high-income countries. The group consists of the 52 countries that the World Bank classified as high income for 2023 (World Bank, 2025) and for which the UNDP published a GII in both 2008 and 2023. The classification for a data year is taken from the World Bank's classification issued in the following year, as for the prior states. Holding the group fixed means that changes in its median between 2008 and 2023 reflect changes in the same countries rather than changes in coverage. The World Bank classified Greenland as high income in every year from 2008 to 2023 (World Bank, 2025) (printed as `greenland_income`). Ranks run from 1 (lowest GII, MMR, and ABR, and highest female share of seats) to 53, including Greenland. Ranks are not computed for education and employment, where Greenland's indicators are defined differently.
- Greenland's vital registration recorded 11 maternal deaths among 39,180 live births between 1983 and 2023, the period to which the MMR model is fitted, and 6 maternal deaths among 13,093 live births in the study period 2008–2023 (Statistics Greenland, n.d., 2026b, 2026f) (printed as `registered` and `registered_study`).

## Methods

**Calculation of the GII.** The GII is computed following the UNDP's technical notes (UNDP, 2025b), in the steps below. The index measures the loss in achievement across reproductive health, empowerment, and the labor market that results from differences between women and men, relative to a reference standard in which both sexes achieve equally. MMR is maternal deaths per 100,000 live births and ABR is births per 1,000 women aged 15–19. $PR$, $SE$, and $LFPR$ are the shares of parliamentary seats, of the population with at least some secondary education, and of the population in the labor force, expressed as proportions, for women ($F$) and men ($M$).

1. *Bounds.* The MMR is bounded between 10 and 1,000, and the shares $PR$, $SE$, and $LFPR$ have a floor of 0.001 (0.1%).

2. *Dimension indices.* Women's reproductive health and the empowerment of each sex are

$$H_F = \sqrt{\frac{10}{\text{MMR}} \cdot \frac{1}{\text{ABR}}}, \qquad E_F = \sqrt{PR_F \cdot SE_F}, \qquad E_M = \sqrt{PR_M \cdot SE_M}.$$

   Reproductive health has no male counterpart and enters the male index as 1.

3. *Geometric means within each sex.*

$$G_F = \left(H_F \cdot E_F \cdot LFPR_F\right)^{1/3}, \qquad G_M = \left(1 \cdot E_M \cdot LFPR_M\right)^{1/3}.$$

4. *Harmonic mean across the sexes.*

$$\text{HARM}(G_F, G_M) = \left[\frac{1}{2}\left(\frac{1}{G_F} + \frac{1}{G_M}\right)\right]^{-1}.$$

5. *Reference standard.* The arithmetic means of the female and male indices in each dimension are combined as

$$\overline{H} = \frac{H_F + 1}{2}, \qquad \overline{E} = \frac{E_F + E_M}{2}, \qquad \overline{LFPR} = \frac{LFPR_F + LFPR_M}{2}, \qquad G_{\overline{F},\overline{M}} = \left(\overline{H} \cdot \overline{E} \cdot \overline{LFPR}\right)^{1/3}.$$

6. *Index.*

$$\text{GII} = 1 - \frac{\text{HARM}(G_F, G_M)}{G_{\overline{F},\overline{M}}}.$$

These steps are implemented in the function `calc_gii` in `gii_greenland.R`. Applied to the UNDP's own component data, they reproduce the published index to within 0.0005 (Table R2). The index is unchanged when the figures for both sexes in a dimension are rescaled by a common factor, so the two substituted indicators affect it only through the ratio of female to male achievement.

**Agreement with the UNDP's published values.** The same code is applied to the UNDP's component data (UNDP, 2025a), and the output is compared with the index that the UNDP reports (Table R2). Differences between Greenland and the Arctic Council states therefore reflect the underlying indicators rather than the calculation. This check confirms the calculation, but not that the two substituted indicators measure what the UNDP's indicators measure.

**Parliamentary seats.** The UNDP takes the share of parliamentary seats held by each sex from the Inter-Parliamentary Union (UNDP, 2025b). The corresponding SDG indicator, 5.5.1(a), is the proportion of seats held by women in national parliaments (United Nations, 2026). In Greenland, a member who leaves the party for which they were elected keeps the mandate (Inatsisartut, 2025b, p. 11). A member who joins Naalakkersuisut can be granted leave from Inatsisartut for that period and remains a member (Inatsisartut, 2025b, p. 52). During an absence, a substitute can be called in at the request of the member's party or candidate association, and the rules of procedure specify when the substitute's period ends, including at the end of a leave (Inatsisartut, n.d.). When a member dies or is granted permanent departure from Inatsisartut, the chair calls in a substitute (Inatsisartut, n.d.). The count therefore includes members on leave and excludes temporary substitutes.

The seat holders are reconstructed from the annual reports of Inatsisartut (Inatsisartut, 2009–2024, 2025a; Landstinget, n.d.). Each report lists the members on December 31, the members on leave and their substitutes, the members who left during the year, and the distribution of seats by party. The year-end lists cannot be counted directly, because they show who sits in the chamber and so include substitutes and leave out members on leave. The verification therefore separates what the reports print from the rule applied to it. `greenland-parliament.csv` transcribes the lists, one row per name and page, so that each row can be checked against a single page. The script then derives the seat holders in each year from that year's report as the members listed on December 31, plus the members on leave, minus the substitutes.

The reports contradict themselves in a few places, and each departure from a printed list is recorded as a correction with its evidence (26 rows). Most concern members of Naalakkersuisut missing from the leave tables, such as five members on leave in 2017 who appear on leave in the 2018 report without any recorded departure. Others concern substitutes listed as on leave, such as Nikkulaat Jeremiassen in 2018 and Agathe Fontain in 2023, and members listed as substitutes, such as Hans Peter Poulsen in 2022 and Karl Tobiassen in 2023. No succession is named in the reports, so each is identified from the dates on which the successor's status changes. For example, Stine Egede left on 26 September 2023, the day on which Hans Aronsen's leave began with Mariia Simonsen as his substitute.

The script tests that every year has 31 different seat holders and that each year-end list equals the previous year's list with that year's recorded changes applied, which compares the year-end lists with the departure tables in the same reports in ten pairs of years. It also compares the party totals with the printed seat distributions (printed as `check_mandates`). These agree in every year except where a substitute changed party, since the reports count Anders Olsen under Siumut in 2010–2012 and Knud Mathiassen as independent in 2023, although both sat as substitutes for Inuit Ataqatigiit. Sex is coded from the photographs in the reports, and the file gives the report and page for each person. The one seat holder never pictured, Vittus Qujaukitsoq, was on leave throughout and is coded from his biography. Table R5 lists the changes behind each year's count, and the GII changes by 0.004 to 0.007 for one woman more or fewer (printed by the script as `parliament_pm1`).

**MMR model.** The MMR is estimated with the Bayesian generalized additive model of Author (2026). Each observed annual ratio is treated as a noisy measurement of a smooth trajectory, modeled as a thin-plate regression spline in calendar year with basis dimension 10. The sampling error of each observation enters as a known standard error, calculated from the rate pooled over the whole series (with 3/8 added to the total number of deaths) and from that year's births. This pooled construction is necessary because an error term based on each year's own count would assign the greatest precision to exactly the years in which no deaths occur. A residual standard deviation absorbs any additional variation. In brms, the model is `mmr | se(obs_se, sigma = TRUE) ~ s(year, bs = "tp", k = 10)` with a Gaussian likelihood.

**Priors.** The priors for the intercept and the residual standard deviation are calibrated on WHO estimates (WHO, 2025) for the reference sample used to develop the model (Author, 2026). This sample consists of the countries that the World Bank classified as high income in every year in which it classified them for the data years 1985–2023 (World Bank, 2025), and that have at least 20 years of WHO estimates in that period. Thirty-one countries meet these criteria (Andorra, Australia, Austria, the Bahamas, Belgium, Brunei Darussalam, Canada, Denmark, Finland, France, Germany, Iceland, Ireland, Israel, Italy, Japan, Kuwait, Luxembourg, Monaco, the Netherlands, New Zealand, Norway, Qatar, San Marino, Singapore, Spain, Sweden, Switzerland, the United Arab Emirates, the United Kingdom, and the United States) (printed as `priors$main`). The intercept prior is a Student-*t* distribution with three degrees of freedom, centered at the median of their mean MMRs (9.29), with a scale equal to the standard deviation of their mean MMRs divided by the square root of three (7.82). The residual prior is a half-*t* distribution with three degrees of freedom and a scale equal to their average within-country standard deviation (4.94). These values match those reported by Author (2026), and with these priors the main specification reproduces the Greenland estimates reported there. The script passes them to Stan rounded to one decimal. The standard deviation of the spline has a half-normal(0, 20) prior.

**Sensitivity to the prior.** Because the choice of reference group mainly affects the level of the MMR, the model is also estimated with three kinds of alternative prior (Table R3). The first is calibrated on four small high-income states whose health systems send patients abroad for care that is not available at home, as Greenland's does to Rigshospitalet in Copenhagen (Bundgaard et al., 2023). These are Andorra, whose health system relies on hospitals outside the country for complicated or uncommon surgical procedures and whose benefits basket includes cross-border care in France and Spain under agreements with these countries (Dubois et al., 2004; Litvinova and Rechel, 2025), Brunei Darussalam, whose government pays for citizens to be treated overseas when public hospitals cannot provide a service (International Trade Administration, n.d.), Iceland, whose health insurance pays for necessary treatment abroad that is not available in Iceland (Iceland Health, 2026), and San Marino, whose social security institute has an agreement with the Romagna local health authority that covers hospital admissions of San Marino residents in Italy (ISS and AUSL della Romagna, 2021). This prior has a center of 13.25, an intercept scale of 11.59, and a residual scale of 7.85 (printed as `priors$abroad_4`). The second kind is calibrated on the five, eight, and twelve countries closest to Greenland in life expectancy and adolescent birth rate (World Bank, n.d.; UNDP, 2025a). The third is a vague prior (Student-*t* scales of 100 for the intercept and 50 for the residual standard deviation). Closeness is the Euclidean distance between standardized means over 2008–2023 of life expectancy and the logarithm of the adolescent birth rate, using countries with at least eight years of data.

**Estimation.** The model is fitted to the full registration history from 1983 to 2023 so that the study period does not sit at the edge of the spline. Four chains of 2,000 iterations, of which 1,000 are warm-up, were run with `adapt_delta = 0.99`, `max_treedepth = 12`, and seed 44. The main model produced no divergent transitions and a maximum R-hat of 1.002. The posterior mean for each year enters the index, so Greenland's GII is computed from the posterior mean MMR rather than averaged over draws. The 10th and 90th percentiles of the draws give the 80% credible intervals reported for the MMR. Because the GII rises monotonically with the MMR when the other indicators are fixed, evaluating it at these two values gives the 10th and 90th percentiles of its posterior distribution. All other indicators are treated as observed without error, so the intervals reflect uncertainty in the MMR alone.

## Tables

### Table R1. Indicators and data sources for Greenland

| Dimension | Indicator | UNDP definition | Source |
| --- | --- | --- | --- |
| Health | Maternal mortality ratio per 100,000 live births | Same | Statistics Greenland (n.d., 2026b, 2026f) |
| Health | Births per 1,000 women aged 15–19 | Same | Statistics Greenland (2026b, 2026e) |
| Empowerment | Female share of parliamentary seats on December 31 | Same | Inatsisartut (2009–2024, 2025a); Landstinget (n.d.) |
| Empowerment | Share aged 16–74 with at least lower secondary education | Share aged 25 and older that has reached a secondary level of education | Statistics Greenland (2026a) |
| Labor market | Employment rate, ages 15 and older | Labor force participation rate | Statistics Greenland (2026c, 2026d) |

### Table R2. Agreement with the UNDP's published GII

| Comparison | Units | Mean absolute deviation | Maximum deviation |
| --- | ---: | ---: | ---: |
| All countries with complete indicators, 2022 | 172 countries | 0.0002 | 0.0005 |
| Eight Arctic Council states, 2008–2023 | 128 country-years | 0.0003 | 0.0005 |

Source: author's calculations from UNDP (2025a).

### Table R3. Sensitivity to the MMR prior

| Prior | MMR, 2023 (80% CI) | GII, 2023 |
| --- | ---: | ---: |
| Main specification (31 high-income countries) | 35.9 (11.9–60.1) | 0.252 |
| Four small high-income states that send patients abroad | 40.4 (17.1–65.0) | 0.262 |
| Vague prior | 45.9 (20.5–71.8) | 0.272 |
| Five closest countries | 50.8 (24.6–77.2) | 0.279 |
| Eight closest countries | 48.3 (22.9–73.7) | 0.275 |
| Twelve closest countries | 49.2 (23.1–74.8) | 0.277 |

The five closest countries are Dominica, Kyrgyzstan, Saint Kitts and Nevis, Samoa, and Tajikistan. The eight closest add Indonesia, Jamaica, and the Syrian Arab Republic, and the twelve closest add Azerbaijan, Egypt, the Philippines, and Trinidad and Tobago. The alternative priors give a 2023 MMR between 40.4 and 50.8 and a GII between 0.262 and 0.279, so the main specification produces the smallest disadvantage for Greenland among those tested. Under the main specification, the lower bound of the 80% credible interval for the 2023 MMR is 11.9, which equals the threshold in Table R4.

### Table R4. Counterfactuals and thresholds

| Quantity | Value |
| --- | ---: |
| GII, 2023 | 0.252 |
| GII, 2023, with the MMR held at its 2008 level | 0.220 |
| GII, 2023, with complete parity in employment and parliamentary representation | 0.223 |
| Next highest GII among the Arctic Council states, 2023 (Russian Federation and United States) | 0.169 |
| Median GII of the high-income reference group, 2023 | 0.078 |
| MMR below which Greenland's 2023 GII would fall to 0.169 | 11.9 |
| Posterior probability that the MMR was higher in 2023 than in 2008 | 0.804 (Monte Carlo standard error 0.006) |

### Table R5. Women holding a seat in Inatsisartut on December 31, and the changes behind each count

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

Source: Inatsisartut (2009–2024, 2025a) and Landstinget (n.d.).

## References

Author (2026). Details omitted for double-anonymized review.

Bundgaard, J. S., Geisler, U. W., Jørgensen, M. E., Mulvad, G., Pedersen, A. S., Voss, J. D., Koch, A., Petersen, M. L., and Bundgaard, H. (2023). Patient referrals from Greenland to Rigshospitalet in Denmark. *Danish Medical Journal*, 70(9), A10220585. [ugeskriftet.dk/dmj/A10220585](https://ugeskriftet.dk/dmj/A10220585)

Dubois, H. F. W., Martínez, F., Cetani, T., and Rico, A. (2004). *Health care systems in transition: Andorra*. Health Care Systems in Transition, 6(3). WHO Regional Office for Europe on behalf of the European Observatory on Health Systems and Policies, Copenhagen. [eurohealthobservatory.who.int/publications/i/andorra-health-system-review-2004](https://eurohealthobservatory.who.int/publications/i/andorra-health-system-review-2004)

Folketinget (1978a). *Forslag til lov om folkeskolen i Grønland* [Bill on the folkeskole in Greenland], L 19, as introduced. Folketingstidende 1978–79. [folketingstidende.dk/samling/19781/lovforslag/L19/19781_L19_som_fremsat.pdf](https://www.folketingstidende.dk/samling/19781/lovforslag/L19/19781_L19_som_fremsat.pdf)

Folketinget (1978b). *Lov nr. 579 af 29. november 1978 om folkeskolen i Grønland* [Act No. 579 of 29 November 1978 on the folkeskole in Greenland], bill L 19 as adopted on 17 November 1978. Folketingstidende 1978–79. [folketingstidende.dk/samling/19781/lovforslag/L19/19781_L19_som_vedtaget.pdf](https://www.folketingstidende.dk/samling/19781/lovforslag/L19/19781_L19_som_vedtaget.pdf)

Iceland Health (2026). Assessment of treatment abroad. Ísland.is, 10 July 2026. [island.is/en/o/iceland-health/news/2026-07-10-assessment-of-treatment-abroad](https://island.is/en/o/iceland-health/news/2026-07-10-assessment-of-treatment-abroad)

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

Inatsisartut (2025a). *Årsberetning for Inatsisartut 2024* [Annual report of Inatsisartut 2024]. Bureau for Inatsisartut, Nuuk. [inatsisartut.gl/media/tdzb5so3/2024\_aarsberetning\_for\_inatsisartut\_da\_low.pdf](https://inatsisartut.gl/media/tdzb5so3/2024_aarsberetning_for_inatsisartut_da_low.pdf)

Inatsisartut (2025b). *Håndbog for Inatsisartut* [Handbook for Inatsisartut], September 2025. [ina.gl/media/pnnk5ja4/a5\_haandbog\_for\_inatsisartut\_sept2025\_da.pdf](https://www.ina.gl/media/pnnk5ja4/a5_haandbog_for_inatsisartut_sept2025_da.pdf)

Inatsisartut (n.d.). *Bemærkninger til Inatsisartuts regler om orlov og midlertidigt fravær fra Inatsisartut samt om indkaldelse af stedfortræder* [Remarks on the rules of Inatsisartut on leave, temporary absence, and the calling in of substitutes], Annex 2 to the proposal to amend the rules of procedure of Inatsisartut. [inatsisartut.gl/media/iqkgssra/4\_4\_bemaerkninger\_til\_bilag2.pdf](https://www.inatsisartut.gl/media/iqkgssra/4_4_bemaerkninger_til_bilag2.pdf)

International Trade Administration (n.d.). Healthcare resource guide: Brunei. U.S. Department of Commerce. [trade.gov/healthcare-resource-guide-brunei](https://www.trade.gov/healthcare-resource-guide-brunei)

ISS and AUSL della Romagna (2021). Accordo di intesa tra l'Azienda USL della Romagna e l'Istituto per la Sicurezza Sociale della Repubblica di San Marino [Agreement between the Romagna local health authority and the Social Security Institute of San Marino], 2021–2022. [iss.sm/on-line/home/accordi-e-collaborazioni/documento49138601.html](https://www.iss.sm/on-line/home/accordi-e-collaborazioni/documento49138601.html)

Landstinget (n.d.). *Landstingets årsberetning 2007* [Annual report of Landstinget 2007]. Nuuk. [inatsisartut.gl/media/ly2mklwr/d-inatsisartut-website-inatsisartutgl-media-7362-2007-aarsberetning-for-landstinget-dk.pdf](https://inatsisartut.gl/media/ly2mklwr/d-inatsisartut-website-inatsisartutgl-media-7362-2007-aarsberetning-for-landstinget-dk.pdf)

Litvinova, Y., and Rechel, B. (Eds.) (2025). *Health systems in action 2025: Andorra*. Health Systems in Action Insight Series. European Observatory on Health Systems and Policies. [eurohealthobservatory.who.int/publications/i/health-systems-in-action-2025-andorra](https://eurohealthobservatory.who.int/publications/i/health-systems-in-action-2025-andorra)

Nordisk Samarbejde (n.d.). *Grundskole i Grønland* [Primary school in Greenland]. Info Norden. [norden.org/da/info-norden/grundskole-i-groenland](https://www.norden.org/da/info-norden/grundskole-i-groenland)

Statistics Greenland (n.d.). *Deaths by time, district, residence, cause of death and sex* [Data set, matrix BEXLD2, table BEELD2, discontinued]. StatBank Greenland. [bank.stat.gl/pxweb/en/Greenland/Greenland\_\_BE\_\_BE99/](https://bank.stat.gl/pxweb/en/Greenland/Greenland__BE__BE99/)

Statistics Greenland (2025). *Befolkningens uddannelsesprofil 2024* [Educational profile of the population 2024]. Nuuk, 25 September 2025. [stat.gl/publ/da/UD/202512/pdf/2024 uddannelsesprofil.pdf](https://stat.gl/publ/da/UD/202512/pdf/2024%20uddannelsesprofil.pdf)

Statistics Greenland (2026a). *Educational attainment (16–74 years) by level of education and sex* [Data set, matrix UDXISCPROH]. StatBank Greenland. [bank.stat.gl](https://bank.stat.gl) (Education, Educational attainment) (retrieved 19 May 2026).

Statistics Greenland (2026b). *Live births by mothers age and cohort* [Data set, matrix BEXFERT, table BEEFERT]. StatBank Greenland. [bank.stat.gl/BEEFERT](https://bank.stat.gl/BEEFERT) (retrieved 18 May 2026).

Statistics Greenland (2026c). *Main employment and employment rate for permanent residents by time, area, place of residence, gender and age* [Data set, matrix ARXBFB05, table AREBFB05]. StatBank Greenland. [bank.stat.gl/pxweb/en/Greenland/Greenland\_\_AR\_\_AR30/](https://bank.stat.gl/pxweb/en/Greenland/Greenland__AR__AR30/) (retrieved 9 December 2026).

Statistics Greenland (2026d). *Main employment and employment rate for permanent residents by time, district, place of residence and gender, 2008–2020* [Data set, matrix ARXBFB5, discontinued]. Arctic Statistics. [www.arcticstat.org/research/details/16690](https://www.arcticstat.org/research/details/16690) (retrieved 9 December 2026).

Statistics Greenland (2026e). *Population by citizenship* [Data set, matrix BEXST6, table BEEST6]. StatBank Greenland. [bank.stat.gl/BEEST6](https://bank.stat.gl/BEEST6) (retrieved 18 May 2026).

Statistics Greenland (2026f). *Underlying causes of death (a-list)* [Data set, matrix SUXLDA1A, table SUELDA1A]. StatBank Greenland. [bank.stat.gl/SUELDA1A](https://bank.stat.gl/SUELDA1A) (retrieved 8 September 2026).

UNDP (2025a). Human Development Report 2025: Gender Inequality Index and component indicators, 2008–2023. Human Development Data Center [data set]. [hdr.undp.org/data-center](https://hdr.undp.org/data-center) (retrieved 19 May 2026).

UNDP (2025b). Human Development Report 2025: Technical notes. Human Development Report Office. [hdr.undp.org/sites/default/files/2025\_HDR/HDR25\_Technical\_Notes.pdf](https://hdr.undp.org/sites/default/files/2025_HDR/HDR25_Technical_Notes.pdf)

UNDP (2025c). Human Development Report 2025: A Matter of Choice. Statistical annex, definitions for Table 5 (Gender Inequality Index). [report.hdr.undp.org/assets/pdfs/UNDP HDR - A Matter of Choice - Full Report.pdf](https://report.hdr.undp.org/assets/pdfs/UNDP%20HDR%20-%20A%20Matter%20of%20Choice%20-%20Full%20Report.pdf)

United Nations (2026). Global indicator framework for the Sustainable Development Goals and targets of the 2030 Agenda for Sustainable Development. United Nations Statistics Division. [unstats.un.org/sdgs/indicators/Global-Indicator-Framework-after-2026-refinement\_Eng.pdf](https://unstats.un.org/sdgs/indicators/Global-Indicator-Framework-after-2026-refinement_Eng.pdf)

WHO (2025). Maternal mortality ratio (per 100 000 live births) [Indicator AC597B1]. Estimates by the UN Maternal Mortality Estimation Inter-agency Group, last updated 10 April 2025. [data.who.int/indicators/i/C071DCB/AC597B1](https://data.who.int/indicators/i/C071DCB/AC597B1) (retrieved 26 March 2026).

World Bank (n.d.). Life expectancy at birth, total (years) [SP.DYN.LE00.IN]. World Development Indicators. [data.worldbank.org/indicator/SP.DYN.LE00.IN](https://data.worldbank.org/indicator/SP.DYN.LE00.IN)

World Bank (2025). Historical classification by income. World Development Indicators, World Bank Data Catalog, dataset 0037712, July 2025 release. [datacatalogfiles.worldbank.org/ddh-published/0037712/DR0095347/CLASS\_hist\_2025\_07\_01.xlsx](https://datacatalogfiles.worldbank.org/ddh-published/0037712/DR0095347/CLASS_hist_2025_07_01.xlsx)