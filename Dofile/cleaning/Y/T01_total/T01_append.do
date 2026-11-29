***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment?
* File   : T01_append.do
* Purpose: Append ABS Census Table 01 (total population by age and sex)
*          across census vintages; construct demographic share variables
* Input  : Data cleaned/ABS_T01_2006census.dta, ABS_T01_2021census.dta
* Output : Data cleaned/ABS_T01_total.dta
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
use "$data/ABS_T01_2006census.dta", clear 
append using "$data/ABS_T01_2021census.dta"
//append using "$data/ABS_T01_2001census.dta"

drop if LGAFINAL21 == 1120 | LGAFINAL21 == 2079 | LGAFINAL21 == 4069 | LGAFINAL21==9001 // Unincorporated or remote areas, Indigenous lands, overseas territories

tab year // 496 * 6, 1996~2021

* Retain totpop/tot_mpop/tot_fpop; create share variables
gen maleshare    = tot_mpop / totpop
gen femaleshare  = tot_fpop / totpop
gen oldshare     = popold / totpop
gen fifteenshare = popfifteen / totpop

keep maleshare femaleshare oldshare fifteenshare totpop tot_mpop tot_fpop LGAFINAL21 year 

save "$data/ABS_T01_total.dta", replace 

