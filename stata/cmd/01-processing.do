********************************************************************************
* Greenland inequality
* Beadle
* 17.02.2025
********************************************************************************

clear all
cls 

cd C:/Users/Beadle/Documents/GitHub/inequality-greenland

********************************************************************************
* Importing deaths from pregnancy
********************************************************************************

import delimited raw\SUXLDA1A_20250217-230132.csv, clear 

drop causes district

rename underlyingcausesofdeathalist deaths

save stata/dat/preg_deaths.dta, replace
ddd
********************************************************************************
* Importing total live births (need total women in greenland)
********************************************************************************

import delimited raw\BEXFERT_20250217-233606.csv, clear 

drop mothersplaceofbirth

rename livebirthsbygreenlandsadministra births

save stata/dat/preg_births.dta, replace
ddd
********************************************************************************
* Importing total adolescent births need total girls, 12 - 19)
********************************************************************************

import delimited raw\BEXFERT_20250217-234155.csv, clear 

drop mothersplaceofbirth

rename mothersage age
rename livebirthsbygreenlandsadministra teen_births

collapse (sum) teen_births, by(time)

save stata/dat/teen_births.dta, replace

********************************************************************************
* Importing total girls, 12 - 19
********************************************************************************

import delimited raw\BEXST6_20250218-001652.csv, clear 

drop citizenship gender 

rename population teen_total

collapse (sum) teen_total, by(time)

save stata/dat/teen_total, replace

********************************************************************************
* Importing total population by gender
********************************************************************************

import delimited raw\BEXST6_20250218-174550.csv, clear 

drop citizenship

reshape wide population, i(time) j(gender) string

rename populationMen pop_male
rename populationWomen pop_female

save stata/dat/population_gender.dta, replace

********************************************************************************
* Importing population with secondary degree by gender
********************************************************************************

import delimited raw\UDXISCPROH_20250218-220333.csv, clear 

drop unit levelofeducation

rename educationalattainment1674years education

reshape wide education, i(time) j(gender) string

rename educationMen edu_male
rename educationWomen edu_female

save stata/dat/education_gender.dta, replace

********************************************************************************
* Importing employment rate by gender (new)
********************************************************************************

import delimited raw\ARXBFB05_20250218-203038.csv, clear 

drop inventoryvariable

rename mainemploymentandemploymentratef emprate

reshape wide emprate, i(time) j(gender) string

rename emprateMen emprate_male
rename emprateWomen emprate_female

save stata/dat/emprate1.dta, replace

********************************************************************************
* Importing employment rate by gender (depracated) and appending
********************************************************************************

import delimited raw\ARXBFB6_old_20250218-203313.csv, clear 

drop inventoryvariable

rename mainemploymentandemploymentratef emprate

reshape wide emprate, i(time) j(gender) string

rename emprateMen emprate_male
rename emprateWomen emprate_female

drop if time > 2015

append using stata/dat/emprate1.dta

********************************************************************************
* Merging all other files
********************************************************************************

foreach file in preg_deaths preg_births teen_births teen_total ///
	population_gender education_gender {
		merge 1:1 time using "stata/dat/`file'.dta"
		drop _merge
}

rename time year

********************************************************************************
********************************************************************************
* Calculations
********************************************************************************
********************************************************************************

********************************************************************************
* Health dimension
********************************************************************************

* Maternal mortality ratio: deaths per 100,000 live births
gen mmr = (deaths / births) * 100000
	replace mmr = 10 if mmr < 10

drop deaths births

* Adolescent birth rate
gen abr = (teen_births / teen_total) * 1000

drop teen_*

********************************************************************************
* Empowerment dimension
********************************************************************************

* Share of seats in parliament
gen ssp_female = 0.226
	replace ssp_female = 0.258 if year >= 2005 & year < 2009
	replace ssp_female = 0.29 if year >= 2010 & year < 2013
	replace ssp_female = 0.323 if year >= 2014 & year < 2018
	replace ssp_female = 0.387 if year >= 2018

gen ssp_male = 0.226
	replace ssp_male = 0.742 if year >= 2005 & year < 2009
	replace ssp_male = 0.71 if year >= 2010 & year < 2013
	replace ssp_male = 0.677 if year >= 2014 & year < 2018
	replace ssp_male = 0.613 if year >= 2018
	
* Share of population with secondary education 
replace edu_male = edu_male / 100
replace edu_female = edu_female / 100

********************************************************************************
* Labor market dimension
********************************************************************************

* Employment rate
replace emprate_female = emprate_female / 100
replace emprate_male = emprate_male / 100

********************************************************************************
* Index calculations
********************************************************************************

* health dimension
gen test_health = (sqrt((10/22) * (1/35.7)) + 1) / 2
gen health = (sqrt((10/mmr) * (1/abr)) + 1) / 2

* empowerment dimension
gen test_empowerment = (sqrt(0.474*0.502) + sqrt(0.526*0.481)) / 2
gen empowerment = (sqrt(ssp_female*edu_female) + sqrt(ssp_male*edu_male)) / 2

* labor dimension
gen test_labor = (0.501 + 0.729) / 2
gen labor = (emprate_female + emprate_male) / 2

* overall
gen test1 = (sqrt((10/22)*(1/35.7)) * sqrt(0.474*0.502) * 0.501)^(1/3) // female
gen female = (sqrt((10/mmr)*(1/abr)) * sqrt(ssp_female*edu_female) * emprate_female)^(1/3) // female

gen test2 = (1 * sqrt(0.526 * 0.481) * 0.729)^(1/3)  // male
gen male = (1 * sqrt(ssp_male * edu_male) * emprate_male)^(1/3)  // male

gen test3 = ((1/2) * ((1/test1) + (1/test2)))^(-1)  // harmonic mean
gen harmean = ((1/2) * ((1/female) + (1/male)))^(-1)  // harmonic mean

gen test4 = (test_health * test_empowerment * test_labor)^(1/3)
gen dims = (health * empowerment * labor)^(1/3)
 
gen test5 = 1 - (test3 / test4)
gen gii = 1 - (harmean / dims)

drop test*

********************************************************************************
* Plotting results
********************************************************************************

twoway (line gii year, lpattern(dash)) ///
       (lowess gii year) ///
       , legend(order(1 "GII" 2 "Lowess smoother") ///
         rows(1)) ///
       ytitle("Gender Inequality Index") ///
       xtitle("Year") ///
       title("Gender Inequality Index Over Time") ///
       note("Source: Your data source here") ///
	   ylabel(0(0.1)0.6) ///
       yscale(range(0 0.6)) ///
       xlabel(2008(4)2024) ///
       xscale(range(2008 2024)) ///
       scheme(s2color)