***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment?
* File   : merge_XY_ABS.do
* Purpose: Merge all outcome variables (T01/T02/T2231/T2433/T2635) with
*          the immigrant share (Xit) and shift-share IV (Zit); construct
*          stacked SD and LD outcome differences; build pre-trend and
*          control variables; produce final analysis dataset
* Input  : Data cleaned/ABS_T*.dta, ABS_immi_final.dta, ABS_metro_LGAFINAL21.dta
*          Data raw/LGAFINAL_ALL_2021H.xlsx, LGAFINAL_ALL_metrostatus1.xlsx
* Output : Data final/ABS_XY_final.dta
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
import excel using "$raw/LGAFINAL_ALL_2021H.xlsx", sheet("LGA2016") firstrow clear
keep LGAFINAL LGAFINAL21

duplicates drop                           
isid LGAFINAL 
tempfile cw_final
save `cw_final'

import excel using "$raw/LGAFINAL_ALL_metrostatus1.xlsx", sheet("LGAFINAL_Metro") firstrow clear
merge 1:1 LGAFINAL using `cw_final', assert(match) nogen

collapse (max) metro outermetro, by(state LGAFINAL21)
drop if inlist(LGAFINAL21, 1120, 2079, 4069, 9001)

gen metro1 = 1 if metro==1 | outermetro==1 
replace metro1= 0 if metro1!=1 

isid LGAFINAL21
save "$data/ABS_metro_LGAFINAL21.dta", replace       
**********************************************************************
use "$data/ABS_T2635_total.dta", clear

merge m:1 LGAFINAL21 year using "$data/ABS_T01_total.dta", assert(3)
drop _merge

merge m:1 LGAFINAL21 year using "$data/ABS_T02_total.dta", assert(3)
drop _merge

// merge m:1 LGAFINAL21 year using "$data/ABS_T04_total.dta", assert(3)
// drop _merge // marriage 

// merge m:1 LGAFINAL21 year using "$data/ABS_T05_total.dta", assert(3)
// drop _merge // marriage 

merge m:1 LGAFINAL21 year using "$data/ABS_T2231_total.dta", assert(3)
drop _merge

merge m:1 LGAFINAL21 year using "$data/ABS_T2433_total.dta", assert(3)
drop _merge

merge m:1 LGAFINAL21 using "$data/ABS_metro_LGAFINAL21.dta"
drop _merge 

merge m:1 LGAFINAL21 year using "$data/ABS_immi_final.dta"
// _merge==2: ABS_immi_final.dta includes 1991 data, which falls outside the panel range
drop _merge 

**********************************************************************
********* outcome variable 
* unemployment rate (unemployed / labor force)
gen laborforce_t_ageall = laborforce_m_ageall  + laborforce_f_ageall 

gen unemp_ratet = unemployed_t_ageall / laborforce_t_ageall 
gen unemp_ratem = unemployed_m_ageall / laborforce_m_ageall 
gen unemp_ratef = unemployed_f_ageall / laborforce_f_ageall 

* skill composition 
gen highsk_share1t = highsk_t / employed_t_ageall
gen highsk_share1m = highsk_m / employed_m_ageall
gen highsk_share1f = highsk_f / employed_f_ageall

gen midsk_share1t  = midsk_t  / employed_t_ageall
gen midsk_share1m  = midsk_m  / employed_m_ageall
gen midsk_share1f  = midsk_f  / employed_f_ageall

gen lowsk_share1t  = lowsk_t  / employed_t_ageall
gen lowsk_share1m  = lowsk_m  / employed_m_ageall
gen lowsk_share1f  = lowsk_f  / employed_f_ageall

* education 
* bachshare_ageall bachmshare_ageall bachfshare_ageall
* bachshare_2034 bachmshare_2034 bachfshare_2034

local outcomes unemp_ratet unemp_ratem unemp_ratef ///
               highsk_share1t highsk_share1m highsk_share1f ///
			   midsk_share1t midsk_share1m midsk_share1f /// 
			   lowsk_share1t lowsk_share1m lowsk_share1f 
               
// bachshare_ageall bachmshare_ageall bachfshare_ageall 

xtset LGAFINAL21 year, delta(5)		
	   
* Stacked first difference: Y_t - Y_{t-5}  (2001 row = 2001-1996 change; 1996 row is missing)
foreach v of local outcomes {
    gen d_`v' = D.`v'
}

* Pre-trend: broadcast the 1996→2001 outcome change (d_Y at year==2001) to all rows of the LGA // control variable in long difference model
foreach y in unemp_ratet unemp_ratem unemp_ratef ///
             highsk_share1t highsk_share1m highsk_share1f ///
             midsk_share1t  midsk_share1m  midsk_share1f ///
             lowsk_share1t  lowsk_share1m  lowsk_share1f {
    egen pre_`y' = max(cond(year==2001, d_`y', .)), by(LGAFINAL21)
}

foreach v of local outcomes {
    egen _y21 = max(cond(year==2021, `v', .)), by(LGAFINAL21)
    egen _y01 = max(cond(year==2001, `v', .)), by(LGAFINAL21)
    gen ld_`v' = _y21 - _y01 if year==2021
    drop _y21 _y01
}

* outcome: differences  (2011행 = 2001->2011, 2021행 = 2011->2021)
local ylist unemp_ratet unemp_ratem unemp_ratef ///
            highsk_share1t highsk_share1m highsk_share1f ///
            midsk_share1t midsk_share1m midsk_share1f ///
            lowsk_share1t lowsk_share1m lowsk_share1f
sort LGAFINAL21 year
foreach v of local outcomes {
    bysort LGAFINAL21 (year): gen ld2_`v' = `v' - `v'[_n-2] ///
        if inlist(year,2011,2021) & year - year[_n-2] == 10
}

* Control variables: levels at the start of each decade (t0 = 2001, 2011)
foreach v in oldshare bachshare_ageall {
    bysort LGAFINAL21 (year): gen `v'_t0 = `v'[_n-2] ///
        if inlist(year,2011,2021) & year - year[_n-2] == 10
}

bysort LGAFINAL21 (year): gen ld2Zit_lead = ld2Zit[_n+2] if year==2011

egen preXit = max(cond(year==2001, dXit, .)), by(LGAFINAL21)   // 1996→2001 change in immigrant share (denominator: pop_i91)
egen preZit = max(cond(year==2001, dZit, .)), by(LGAFINAL21)   // 1996→2001 shift-share instrument
**********************************************************************
order LGAFINAL21 year 
sort LGAFINAL21 year 

// lagged control variable
gen oldshare_lag    = L.oldshare 
gen fifteenshare_lag    = L.fifteenshare
gen bachshare_ageall_lag = L.bachshare_ageall

// time trend*control 
gen trend = (year - 2001) / 5 

egen oldshare_base = max(cond(year==2001, oldshare_lag, .)), by(LGAFINAL21)
egen fifteenshare_base = max(cond(year==2001, fifteenshare_lag, .)), by(LGAFINAL21)
egen bach_base          = max(cond(year==2001, bachshare_ageall_lag, .)), by(LGAFINAL21)

gen old_trend = oldshare_base * trend if year>=2001 
gen fifteen_trend = fifteenshare_base * trend if year>=2001
gen bach_trend    = bach_base    * trend if year>=2001

// 2001 baseline control (for long difference)
egen oldshare_01 = max(cond(year==2001, oldshare, .)), by(LGAFINAL21)
egen fifteenshare_01 = max(cond(year==2001, fifteenshare, .)), by(LGAFINAL21)
egen bachshare_01 = max(cond(year==2001, bachshare_ageall, .)), by(LGAFINAL21)

save "$final/ABS_XY_final.dta", replace 
