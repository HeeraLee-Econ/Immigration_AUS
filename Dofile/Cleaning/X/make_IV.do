***********************************************************************
* Which Origins Drive Estimates of Immigration's Employment Effects? Evidence from Australia
* File   : make_IV.do
* Purpose: Construct the shift-share immigrant share (Xit) and
*          shift-share instrument (Zit) for each LGA-year; uses 1991
*          settlement shares from 29 origin groups as instruments
* Input  : Data interim/X/COB[year]_robust_from[census]_v501.dta
*          Data interim/X/COB1991_robust_from2001_v502.dta
* Output : Data cleaned/ABS_immi_final.dta
*          Data interim/X/processingIV.dta
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main "/ENTER_YOUR_PROJECT_PATH"
global raw "${main}/Data raw"
global data "${main}/Data cleaned"
global interim "${main}/Data interim"
global final "${main}/Data final"
set more off

local years  1991 1996 2001 2006 2011 2016 2021
local census 2001 2001 2001 2016 2016 2016 2021

* Reshape to long format
local n : word count `years'
forvalues k = 1/`n' {
    local y : word `k' of `years'
    local c : word `k' of `census'
    if `k'==1 use "$interim/X/COB`y'_robust_from`c'_v501.dta", clear
    else       append using "$interim/X/COB`y'_robust_from`c'_v501.dta"
}

order countrycode LGAFINAL21 year
sort countrycode LGAFINAL21 year

drop if LGAFINAL21 == 1120 | LGAFINAL21 == 2079 | LGAFINAL21 == 4069 | LGAFINAL21==9001 // unincorporated areas, remote Indigenous lands, and offshore territories

tab year
isid LGAFINAL21 countrycode year

save "$interim/X/COB_X_long.dta", replace
********************************************************************************
* Construct X, IV 

use "$interim/X/COB_X_long.dta", clear 

order LGAFINAL21 countrycode year
label var pop "Population including Aus, pop i,k,t"
label var pop_immi "Immigration excluding Aus, Immi i,k,t"
label var totimmi "Immi i,t"
label var tot_pop "total population within region - including Aus, pop i,t"
label var national_pop "total immigrants from same origin countries, immi k,t"

* 1. M i,k,t = immi i,k,t = pop_immi 
ren pop_immi immi_ikt  

* 2. M k,t = immi k,t = national_pop 
br if national_pop == 0 // only Australia
ren national_pop immi_kt 

* 3. M i,t = immi i,t = totimmi 
ren totimmi immi_it 

* 4. popi,t = tot_pop 
ren tot_pop pop_it 

* 4.1. pop i,1991 
preserve
    keep if year == 1991
    collapse (sum) pop_i91 = pop, by(LGAFINAL21)
    tempfile pop91
    save `pop91', replace
restore
merge m:1 LGAFINAL21 using `pop91', nogen

sort LGAFINAL21 year 

* 5. Xit 
gen Xit = immi_it / pop_i91 

label var Xit "immigration share(denominator:pop i,91)"
********************************************************************
* ===== Construct IV (share) — stock level (g_k,t) =====
* 1. immi i,k,91 + immi k,91 
* 1.1. immi i,k,91 
preserve
    keep if year == 1991
    collapse (sum) immi_ik91 = immi_ikt, by(LGAFINAL21 countrycode)
    keep LGAFINAL21 countrycode immi_ik91
    tempfile base91
    save `base91', replace 
restore
merge m:1 LGAFINAL21 countrycode using `base91', nogen

sort LGAFINAL21 countrycode year // check 

* 1.2. immi k,91 
preserve
    keep if year == 1991
    keep countrycode immi_kt
    duplicates drop countrycode, force   // keep one row per origin country
    rename immi_kt immi_k91
    tempfile base91
    save `base91', replace
restore
merge m:1 countrycode using `base91', nogen

sort LGAFINAL21 countrycode year // check 

* 3. immi i,k,91 / immi k,91. 
gen share91 = immi_ik91 / immi_k91

* 4. Zit (IV)
gen Zit_p = share91 * immi_kt
bysort LGAFINAL21 year: egen Zit_b = total(Zit_p)

gen Zit = Zit_b / pop_i91 

label var Zit "IV(denominator:pop i,91)"

gen g_kt = immi_kt
* ===== Construct IV (share) — first difference (Δg_k,t: 5-year) =====
bysort LGAFINAL21 countrycode (year): gen dimmi_ikt = immi_ikt - immi_ikt[_n-1] if year - year[_n-1] == 5
bysort LGAFINAL21 countrycode (year): gen dg_kt     = immi_kt  - immi_kt[_n-1]  if year - year[_n-1] == 5
label var dimmi_ikt "Δ immi i,k,t (5yr)"
label var dg_kt     "g_kt first diff: M k,t - M k,t-5"

bysort LGAFINAL21 year: egen dimmi_it = total(dimmi_ikt), missing
gen dXit = dimmi_it / pop_i91
label var dXit "first-diff immigration share (denominator: pop i,91)"

gen dZit_p = share91 * dg_kt
bysort LGAFINAL21 year: egen dZit_b = total(dZit_p), missing
gen dZit = dZit_b / pop_i91
label var dZit "first-diff IV (denominator: pop i,91)"

* ===== Construct IV (share) — long difference (g_k,2021 - g_k,2001) =====
foreach v in immi_ikt immi_kt {
    egen _`v'21 = max(cond(year==2021, `v', .)), by(LGAFINAL21 countrycode)
    egen _`v'01 = max(cond(year==2001, `v', .)), by(LGAFINAL21 countrycode)
}
gen ldimmi_ikt = _immi_ikt21 - _immi_ikt01 if year==2021
gen ldg_kt     = _immi_kt21  - _immi_kt01  if year==2021
label var ldimmi_ikt "Δ immi i,k (2001-2021)"
label var ldg_kt     "g_kt long diff: M k,2021 - M k,2001"
drop _immi_ikt21 _immi_ikt01 _immi_kt21 _immi_kt01

bysort LGAFINAL21 year: egen ldimmi_it = total(ldimmi_ikt), missing
gen ldXit = ldimmi_it / pop_i91
label var ldXit "long-diff immigration share (2001-2021, denominator: pop i,91)"

gen ldZit_p = share91 * ldg_kt
bysort LGAFINAL21 year: egen ldZit_b = total(ldZit_p), missing
gen ldZit = ldZit_b / pop_i91
label var ldZit "long-diff IV (2001-2021, denominator: pop i,91)"

* ===== Construct IV (share) — stacked long difference (10-year periods: 2001-2011, 2011-2021) =====
* Note: ld2Xit and ld2Zit are constructed here for completeness but not used in the main analysis
bysort LGAFINAL21 countrycode (year): gen ld2immi_ikt = immi_ikt - immi_ikt[_n-2] ///
    if inlist(year,2011,2021) & year - year[_n-2] == 10
bysort LGAFINAL21 countrycode (year): gen ld2g_kt = immi_kt - immi_kt[_n-2] ///
    if inlist(year,2011,2021) & year - year[_n-2] == 10
label var ld2immi_ikt "Δ immi i,k (10yr, 2001-11 / 2011-21)"
label var ld2g_kt     "g_kt 10yr diff: M k,t - M k,t-10"

bysort LGAFINAL21 year: egen ld2immi_it = total(ld2immi_ikt), missing
gen ld2Xit = ld2immi_it / pop_i91
label var ld2Xit "stacked LD immigration share (10yr, denominator: pop i,91)"

gen ld2Zit_p = share91 * ld2g_kt
bysort LGAFINAL21 year: egen ld2Zit_b = total(ld2Zit_p), missing
gen ld2Zit = ld2Zit_b / pop_i91
label var ld2Zit "stacked LD IV (10yr, denominator: pop i,91)"

**********************************************************************
* Leave-one-country-out IV for robustness: stock, first-diff, and long-diff versions
* X is unchanged (total immigrants); only the instrument drops the excluded country's slice
**********************************************************************
local countries IND CHN MYS LKA PHL
local cnames    India China Malaysia SriLanka Philippines  

local n : word count `countries'
forvalues k = 1/`n' {
    local code : word `k' of `countries'
    local name : word `k' of `cnames'

    * Prefix: "" = stock, d = first diff, ld = long diff, ld2 = stacked long diff
    foreach p in "" d ld ld2 {
        gen `p'Zit_p_excl = `p'Zit_p if countrycode != "`code'"
        bysort LGAFINAL21 year: egen `p'Zit_b_excl = total(`p'Zit_p_excl), missing
        gen `p'Zit_excl`name' = `p'Zit_b_excl / pop_i91
        label var `p'Zit_excl`name' "Leave-one-country-out IV, `p' (excluding `name')"
        drop `p'Zit_p_excl `p'Zit_b_excl
    }
}

assert pop_it == pop_i91 if year==1991 // for check

**********************************************************************
* Cumulative leave-top-j-out IV (long diff): sequentially exclude top-j countries by Rotemberg weight
**********************************************************************
local order IND CHN MYS LKA PHL
gen byte _drop = 0
local j = 0
foreach c of local order {
    local ++j
    replace _drop = 1 if countrycode == "`c'"
    foreach p in ld ld2 {
        gen `p'Zit_p_cum = `p'Zit_p if _drop==0
        bysort LGAFINAL21 year: egen `p'Zit_b_cum = total(`p'Zit_p_cum), missing
        gen `p'Zit_exclTop`j' = `p'Zit_b_cum / pop_i91
        label var `p'Zit_exclTop`j' "Leave-top-`j'-out IV, `p'"
        drop `p'Zit_p_cum `p'Zit_b_cum
    }
}
drop _drop

save "$interim/X/processingIV.dta", replace // save for rotemberg weight
***************************************************************************
keep LGAFINAL21 year Xit Zit dXit dZit ldXit ldZit ld2Xit ld2Zit immi_it ///
     Zit_excl* dZit_excl* ldZit_excl* ld2Zit_excl*
	 
duplicates drop LGAFINAL21 year, force

save "$data/ABS_immi_final.dta", replace
