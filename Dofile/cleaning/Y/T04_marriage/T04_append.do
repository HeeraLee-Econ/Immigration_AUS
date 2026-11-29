***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment?
* File   : T04_append.do
* Purpose: Append ABS Census Table 04 (marital status by age and sex)
*          across census vintages; construct never-married sex ratio
*          for marriage market analysis
* Input  : Data cleaned/ABS_T04_2006census.dta, ABS_T04_2021census.dta
* Output : Data cleaned/ABS_T04_total.dta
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
use "$data/ABS_T04_2006census.dta", clear 

append using "$data/ABS_T04_2021census.dta"

drop if LGAFINAL21 == 1120 | LGAFINAL21 == 2079 | LGAFINAL21 == 4069 | LGAFINAL21==9001 // Unincorporated or remote areas, Indigenous lands, overseas territories

tab year // 496 * 6, 1996~2021

**********************************************************************
* share/비율 변수: married share, married m/f share, never married m/f share,
*                  + 결혼시장 성비(marriage market sex ratio = 미혼남/미혼여)
**********************************************************************
* 20-34
gen nevermarried_m_2034 = nevermarried_m_2024 + nevermarried_m_2529 + nevermarried_m_3034
gen nevermarried_f_2034 = nevermarried_f_2024 + nevermarried_f_2529 + nevermarried_f_3034

*----- 20-39 -----
gen nevermarried_m_2039 = nevermarried_m_2024 + nevermarried_m_2529 + nevermarried_m_3034 + nevermarried_m_3539
gen nevermarried_f_2039 = nevermarried_f_2024 + nevermarried_f_2529 + nevermarried_f_3034 + nevermarried_f_3539

*----- 25-39 -----
gen nevermarried_m_2539 = nevermarried_m_2529 + nevermarried_m_3034 + nevermarried_m_3539
gen nevermarried_f_2539 = nevermarried_f_2529 + nevermarried_f_3034 + nevermarried_f_3539

gen nmsexratio_2034 = nevermarried_m_2034 / nevermarried_f_2034
gen nmsexratio_2039 = nevermarried_m_2039 / nevermarried_f_2039
gen nmsexratio_2539 = nevermarried_m_2539 / nevermarried_f_2539

keep LGAFINAL21 year nmsexratio_2034 nmsexratio_2039 nmsexratio_2539

**********************************************************************
* 3. Check: missing sex ratio (zero never-married women) count and range
**********************************************************************
summarize nmsexratio_2034 nmsexratio_2039 nmsexratio_2539
count if missing(nmsexratio_2034) | missing(nmsexratio_2039) | missing(nmsexratio_2539)

save "$data/ABS_T04_total.dta", replace
