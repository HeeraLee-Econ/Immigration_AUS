***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia
* File   : make_Rotemberg.do
* Purpose: Construct Rotemberg (GPS 2020) weights for the shift-share
*          instrument decomposition; identifies which origin countries
*          drive the identifying variation
* Input  : Data interim/ABS/X/processingIV.dta
*          Data interim/ABS/X/COB1991_robust_from2001_v502.dta
*          Data cleaned/ABS_immi_final.dta
* Output : Data cleaned/ABS_immi_rotem.dta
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
set more off

use "$interim/X/COB1991_robust_from2001_v502.dta", clear
label var pop_i91 "population in LGA in year 1991"

expand 7
bys LGAFINAL21 (year): gen copy_id = _n

local yrs 1991 1996 2001 2006 2011 2016 2021
forvalues c = 1/7 {
    local yr : word `c' of `yrs'
    replace year = `yr' if copy_id==`c'
}

drop copy_id
sort LGAFINAL21 year

tempfile share91wide 
save `share91wide'.dta, replace

* ---- Reshape g_kt to wide by country ----
use "$interim/X/processingIV.dta", clear
keep LGAFINAL21 year countrycode g_kt dg_kt ldg_kt ld2g_kt

reshape wide g_kt dg_kt ldg_kt ld2g_kt, i(LGAFINAL21 year) j(countrycode) string
drop g_ktAUS dg_ktAUS ldg_ktAUS ld2g_ktAUS

* ---- Merge Xit/Zit with 1991 settlement shares and population ----
merge m:1 LGAFINAL21 year using "$data/ABS_immi_final.dta", nogen
merge m:1 LGAFINAL21 year using `share91wide'.dta, nogen

save "$data/ABS_immi_rotem.dta", replace
