***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment?
* File   : T2433_append.do
* Purpose: Append ABS Census Table 24 (2006 vintage) and Table 33 (2021
*          vintage) labor force status data; construct employment,
*          unemployment, and labor force participation variables
* Input  : Data cleaned/ABS_T24_2006census.dta, ABS_T33_2021census.dta
* Output : Data cleaned/ABS_T2433_total.dta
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
use "$data/ABS_T24_2006census.dta", clear 
append using "$data/ABS_T33_2021census.dta"
//append using "$data/ABS_T24_2001census.dta"

drop if LGAFINAL21 == 1120 | LGAFINAL21 == 2079 | LGAFINAL21 == 4069 | LGAFINAL21==9001 // Unincorporated or remote areas, Indigenous lands, overseas territories

tab year // 496 * 6, 1996~2021
**********************************************************************
// pop15 = employed + unemployed + not in the labor force (excluding not stated status)

gen pop15_m = employed_m_ageall + unemployed_m_ageall + notinlf_m_ageall
gen pop15_f = employed_f_ageall + unemployed_f_ageall + notinlf_f_ageall
gen pop15_t = pop15_m + pop15_f 

gen employed_t_ageall   = employed_m_ageall   + employed_f_ageall
gen unemployed_t_ageall = unemployed_m_ageall + unemployed_f_ageall
gen notinlf_t_ageall    = notinlf_m_ageall    + notinlf_f_ageall

keep LGAFINAL21 year employed_m_ageall employed_f_ageall employed_t_ageall unemployed_m_ageall unemployed_f_ageall unemployed_t_ageall laborforce_m_ageall laborforce_f_ageall notinlf_m_ageall notinlf_f_ageall notinlf_t_ageall  pop15_t pop15_f pop15_m 

save "$data/ABS_T2433_total.dta", replace
