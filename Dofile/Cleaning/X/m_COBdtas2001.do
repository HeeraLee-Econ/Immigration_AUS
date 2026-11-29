***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia
* File   : m_COBdtas2001.do
* Purpose: Parse ABS 2001 Census country-of-birth (COB) Excel files for each LGA;
*          produces one cob<i>.dta per LGA for years 1991, 1996, 2001
* Input  : Data raw/2001/<lga_id>.xls (ABS Census community profiles)
* Output : Data interim/X/2001/cob<i>.dta  (one per LGA)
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
cd "$raw/2001"

forvalues i = 1(1)625 {
import excel using `i'.xls, sheet("T 07A") clear
keep A
keep in 2
ren A lga_info
compress
gen LGA2001 = `i'
sort LGA2001
tempfile lga
save `lga'.dta, replace

import excel using `i'.xls, sheet("T 07A") clear

keep in 10/37
keep A B C D F G H J K L
drop if A==""

replace B = "" if B==".."
replace B ="" if B=="n.a."
replace C = "" if C==".."
replace C ="" if C=="n.a."
replace D = "" if D==".."
replace D ="" if D=="n.a."
replace F = "" if F==".."
replace F ="" if F=="n.a."
replace G = "" if G==".."
replace G ="" if G=="n.a."
replace H = "" if H==".."
replace H ="" if H=="n.a."
replace J = "" if J==".."
replace J ="" if J=="n.a."
replace K = "" if K==".."
replace K ="" if K=="n.a."
replace L = "" if L==".."
replace L ="" if L=="n.a."

destring B C D F G H J K L, replace

ren B M1
ren C F1
ren D T1

ren F M2
ren G F2
ren H T2

ren J M3
ren K F3
ren L T3

gen LGA2001 = `i'

sort LGA2001

tempfile lgat
save `lgat'.dta, replace

import excel using `i'.xls, sheet("T 07B") clear

keep in 10/36 
keep A B C D F G H J K L
drop if A==""

replace B = "" if B==".."
replace B ="" if B=="n.a."
replace C = "" if C==".."
replace C ="" if C=="n.a."
replace D = "" if D==".."
replace D ="" if D=="n.a."
replace F = "" if F==".."
replace F ="" if F=="n.a."
replace G = "" if G==".."
replace G ="" if G=="n.a."
replace H = "" if H==".."
replace H ="" if H=="n.a."
replace J = "" if J==".."
replace J ="" if J=="n.a."
replace K = "" if K==".."
replace K ="" if K=="n.a."
replace L = "" if L==".."
replace L ="" if L=="n.a."

destring B C D F G H J K L, replace

ren B M1
ren C F1
ren D T1

ren F M2
ren G F2
ren H T2

ren J M3
ren K F3
ren L T3

gen LGA2001 = `i'
sort LGA2001

append using `lgat'.dta

merge m:1 LGA2001 using `lga'.dta
drop _merge

compress

save "$interim/X/2001/cob`i'.dta", replace
}

