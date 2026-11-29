***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia
* File   : T2231_append.do
* Purpose: Append ABS Census Table 22 (2006 vintage) and Table 31 (2021
*          vintage) educational attainment data; construct bachelor-degree
*          share by age group and sex
* Input  : Data cleaned/ABS_T22_2006census.dta, ABS_T31_2021census.dta
* Output : Data cleaned/ABS_T2231_total.dta
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main "/Users/ihuila/Research/AUS_immigration"
global raw "${main}/Data raw"
global data "${main}/Data cleaned"
global interim "${main}/Data interim"
global final "${main}/Data final"
use "$data/ABS_T22_2006census.dta", clear 
append using "$data/ABS_T31_2021census.dta"

drop if LGAFINAL21 == 1120 | LGAFINAL21 == 2079 | LGAFINAL21 == 4069 | LGAFINAL21==9001 // Unincorporated or remote areas, Indigenous lands, overseas territories

tab year // 496 * 6, 1996~2021

**********************************************************************
* Aggregate to 20–34: T22/T31 already use 25–34 as one bracket, so sum 20–24 + 25–34
* (unlike T04/T24 which split further into 25–29 and 30–34)
**********************************************************************
gen postgrad_m_2034   = postgrad_m_2024   + postgrad_m_2534
gen postgrad_f_2034   = postgrad_f_2024   + postgrad_f_2534
gen graddip_m_2034    = graddip_m_2024    + graddip_m_2534
gen graddip_f_2034    = graddip_f_2024    + graddip_f_2534
gen bachelor_m_2034   = bachelor_m_2024   + bachelor_m_2534
gen bachelor_f_2034   = bachelor_f_2024   + bachelor_f_2534
gen grandtotal_m_2034 = grandtotal_m_2024 + grandtotal_m_2534
gen grandtotal_f_2034 = grandtotal_f_2024 + grandtotal_f_2534

**********************************************************************
* bach+ = postgrad + graddip + bachelor (advdip/diploma excluded: below bachelor level)
**********************************************************************
* All ages (ageall)
gen bach_m_ageall = postgrad_m_ageall + graddip_m_ageall + bachelor_m_ageall
gen bach_f_ageall = postgrad_f_ageall + graddip_f_ageall + bachelor_f_ageall

gen bachshare_ageall  = (bach_m_ageall + bach_f_ageall) / (grandtotal_m_ageall + grandtotal_f_ageall)
gen bachmshare_ageall = bach_m_ageall / grandtotal_m_ageall
gen bachfshare_ageall = bach_f_ageall / grandtotal_f_ageall

* Ages 20-34
gen bach_m_2034 = postgrad_m_2034 + graddip_m_2034 + bachelor_m_2034
gen bach_f_2034 = postgrad_f_2034 + graddip_f_2034 + bachelor_f_2034

gen bachshare_2034  = (bach_m_2034 + bach_f_2034) / (grandtotal_m_2034 + grandtotal_f_2034)
gen bachmshare_2034 = bach_m_2034 / grandtotal_m_2034
gen bachfshare_2034 = bach_f_2034 / grandtotal_f_2034

label var bachshare_ageall  "Bachelor's degree or higher share (all ages, both sexes)"
label var bachmshare_ageall "Bachelor's degree or higher share (all ages, male)"
label var bachfshare_ageall "Bachelor's degree or higher share (all ages, female)"
label var bachshare_2034    "Bachelor's degree or higher share (age 20-34, both sexes)"
label var bachmshare_2034   "Bachelor's degree or higher share (age 20-34, male)"
label var bachfshare_2034   "Bachelor's degree or higher share (age 20-34, female)"

keep LGAFINAL21 year bachshare_ageall bachmshare_ageall bachfshare_ageall bachshare_2034 bachmshare_2034 bachfshare_2034 

* check 
local bachshare_ageall bachmshare_ageall bachfshare_ageall bachshare_2034 bachmshare_2034 bachfshare_2034

foreach v of local sharevars {
    summarize `v', meanonly
    di as text "`v': min=" %6.4f r(min) "  max=" %6.4f r(max)

    count if `v' > 1 & !missing(`v')
    if r(N) > 0 {
        di as error ">>> `v' has `r(N)' obs exceeding 1"
    }
}

save "$data/ABS_T2231_total.dta", replace 
