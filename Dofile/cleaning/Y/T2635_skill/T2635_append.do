***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment?
* File   : T2635_append.do
* Purpose: Append ABS Census Table 26 (2006 vintage) and Table 35 (2021
*          vintage) occupation data; construct high-, middle-, and
*          low-skill employment shares
* Input  : Data cleaned/ABS_T26_2006census.dta, ABS_T35_2021census.dta
* Output : Data cleaned/ABS_T2635_total.dta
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
use "$data/ABS_T26_2006census.dta", clear 
append using "$data/ABS_T35_2021census.dta"
//append using "$data/ABS_T26_2001census.dta"

drop if LGAFINAL21 == 1120 | LGAFINAL21 == 2079 | LGAFINAL21 == 4069 | LGAFINAL21==9001 

tab year // 496 * 6, 1996~2021
**********************************************************************
*   highsk = Managers + Professionals
*   midsk  = Technicians and Trades Workers + Community and Personal Service Workers
*            + Clerical and Administrative Workers + Machinery Operators and Drivers
*   lowsk  = Sales Workers  + Labourers
**********************************************************************
gen highsk_m = managers_m + professionals_m
gen highsk_f = managers_f + professionals_f
gen highsk_t = highsk_m + highsk_f 

gen midsk_m = techtrades_m + comservice_m + clerical_m + machinery_m 
gen midsk_f = techtrades_f + comservice_f + clerical_f + machinery_f
gen midsk_t = midsk_m + midsk_f 

gen lowsk_m = sales_m + labourers_m
gen lowsk_f = sales_f  + labourers_f
gen lowsk_t = lowsk_m + lowsk_f 

keep LGAFINAL21 year highsk_m highsk_f highsk_t midsk_m midsk_f midsk_t lowsk_m lowsk_f lowsk_t managers_m managers_f professionals_m professionals_f techtrades_m techtrades_f comservice_m comservice_f clerical_m clerical_f sales_m sales_f machinery_m machinery_f labourers_m labourers_f

save "$data/ABS_T2635_total.dta", replace
