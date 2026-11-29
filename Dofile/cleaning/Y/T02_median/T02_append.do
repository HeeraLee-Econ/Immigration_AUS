***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment?
* File   : T02_append.do
* Purpose: Append ABS Census Table 02 (median income and rent) across
*          census vintages; output LGA-level median statistics panel
* Input  : Data cleaned/ABS_T02_2006census.dta, ABS_T02_2021census.dta
* Output : Data cleaned/ABS_T02_total.dta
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
use "$data/ABS_T02_2006census.dta", clear 
append using "$data/ABS_T02_2021census.dta"
//append using "$data/ABS_T02_2001census.dta"

drop if LGAFINAL21 == 1120 | LGAFINAL21 == 2079 | LGAFINAL21 == 4069 | LGAFINAL21==9001 // Unincorporated or remote areas, Indigenous lands, overseas territories

tab year // 496 * 6, 1996~2021

save "$data/ABS_T02_total.dta", replace 
