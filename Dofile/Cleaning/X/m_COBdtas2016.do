***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia
* File   : m_COBdtas2016.do
* Purpose: Parse ABS 2016 Census country-of-birth (COB) Excel files for each LGA;
*          produces one cob<i>.dta per LGA for years 2006, 2011, 2016
* Input  : Data raw/2016/<lga_id>.XLS (ABS 2016 Census community profiles)
* Output : Data interim/X/2016/cob<i>.dta  (one per LGA)
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all
	global main "/Users/ihuila/Research/AUS_immigration"
	global raw "${main}/Data raw"
	global data "${main}/Data cleaned"
	global interim "${main}/Data interim"
	global final "${main}/Data final"
	
set more off
************************************************************************
cd "$raw/2016"

forvalues i = 1(1)544 {
import excel using `i'.XLS, sheet("T 08") clear
keep A
keep in 2
ren A lga_info
compress
gen LGA2016 = `i'
sort LGA2016
tempfile lga
save `lga'.dta, replace

import excel using `i'.XLS, sheet("T 08") clear

keep in 11/47
keep A B C D F G H J K L
drop if A==""

replace B = "" if B==".."
replace C = "" if C==".."
replace D = "" if D==".."
replace F = "" if F==".."
replace G = "" if G==".."
replace H = "" if H==".."
replace J = "" if J==".."
replace K = "" if K==".."
replace L = "" if L==".."

destring B C D F G H J K L, replace

drop if B==. & C==. & D==. & F==. & G==. & H==. & J==. & K==. & L==.

ren B M1
ren C F1
ren D T1

ren F M2
ren G F2
ren H T2

ren J M3
ren K F3
ren L T3

gen LGA2016 = `i'

sort LGA2016
merge m:1 LGA2016 using `lga'.dta
drop _merge

compress
save "$interim/X/2016/cob`i'.dta", replace
}

