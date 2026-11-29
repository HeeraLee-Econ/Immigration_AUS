***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia
* File   : T24_from2006.do
* Purpose: Parse ABS Census T24 (Labor Force by Sex) for LGA-year employment status panel;
*          2006 census (contains years 1996, 2001, 2006)
* Input  : Data raw/[census year]/<lga_id>.xls/xlsx
*          Data raw/LGAFINAL_ALL_2021H.xlsx (LGA concordance)
* Output : Data cleaned/ABS_T24_2006census.dta
*          Data interim/Y/Y/.../
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all
	global main "/Users/ihuila/Research/AUS_immigration"
	global raw "${main}/Data raw"
	global data "${main}/Data cleaned"
	global interim "${main}/Data interim"
	global final "${main}/Data final"
**********************************************************************
set more off

local lgavar "LGA2006"
local nfiles = 671
**********************************************************************
* PART 1: Combine T24a+T24b (males) and T24c+T24d (females) for each of 671 LGAs;
*          saves one cob<i>.dta per LGA (long: year x sex x age group)
**********************************************************************
cd "$raw/2006"

forvalues i = 1/`nfiles' {

    * 2006 files are mixed xls/xlsx; check both extensions
    local ext ""
    capture confirm file "`i'.xls"
    if !_rc local ext "xls"
    else {
        capture confirm file "`i'.xlsx"
        if !_rc local ext "xlsx"
    }
    if "`ext'"=="" {
        di as error "SKIP: T24 2006 i=`i' (xls/xlsx not found/locked)"
        continue
    }

    * read LGA label from row 2 (T 24a sheet)
    capture noisily import excel using `i'.`ext', sheet("T 24a") clear
    if _rc {
        di as error "SKIP: T24 2006 i=`i' (T 24a sheet not found)"
        continue
    }
    keep A
    keep in 2
    ren A lga_info
    gen `lgavar' = `i'
    tempfile lga
    save `lga'.dta, replace

    * ---- T 24a: MALES — two year blocks (1996, 2001) ----
    import excel using `i'.`ext', sheet("T 24a") clear
    keep A B F J L M O

    gen year = .
    replace year = 1996 if B=="1996 CENSUS - MALES"
    replace year = 2001 if B=="2001 CENSUS - MALES"
    forvalues r = 1/30 {
        replace year = year[_n-1] if missing(year) & _n>1
    }

    keep if inlist(A, "15-19 years","20-24 years","25-29 years","30-34 years","35-39 years","40-44 years","Total")

    rename (F J L M O) (employed unemployed laborforce notinlf grandtotal)
    destring employed unemployed laborforce notinlf grandtotal, replace force

    keep year A employed unemployed laborforce notinlf grandtotal
    tempfile parta
    save `parta'.dta, replace

    * ---- T 24b: MALES — one year block (2006) ----
    import excel using `i'.`ext', sheet("T 24b") clear
    keep A B F J L M O

    gen year = .
    replace year = 2006 if B=="2006 CENSUS - MALES"
    forvalues r = 1/30 {
        replace year = year[_n-1] if missing(year) & _n>1
    }

    keep if inlist(A, "15-19 years","20-24 years","25-29 years","30-34 years","35-39 years","40-44 years","Total")

    rename (F J L M O) (employed unemployed laborforce notinlf grandtotal)
    destring employed unemployed laborforce notinlf grandtotal, replace force

    keep year A employed unemployed laborforce notinlf grandtotal
    append using `parta'.dta
    gen sex = "m"

    tempfile males
    save `males'.dta, replace

    * ---- T 24c: FEMALES — two year blocks (1996, 2001) ----
    import excel using `i'.`ext', sheet("T 24c") clear
    keep A B F J L M O

    gen year = .
    replace year = 1996 if B=="1996 CENSUS - FEMALES"
    replace year = 2001 if B=="2001 CENSUS - FEMALES"
    forvalues r = 1/30 {
        replace year = year[_n-1] if missing(year) & _n>1
    }

    keep if inlist(A, "15-19 years","20-24 years","25-29 years","30-34 years","35-39 years","40-44 years","Total")

    rename (F J L M O) (employed unemployed laborforce notinlf grandtotal)
    destring employed unemployed laborforce notinlf grandtotal, replace force

    keep year A employed unemployed laborforce notinlf grandtotal
    tempfile partc
    save `partc'.dta, replace

    * ---- T 24d: FEMALES — one year block (2006) ----
    import excel using `i'.`ext', sheet("T 24d") clear
    keep A B F J L M O

    gen year = .
    replace year = 2006 if B=="2006 CENSUS - FEMALES"
    forvalues r = 1/30 {
        replace year = year[_n-1] if missing(year) & _n>1
    }

    keep if inlist(A, "15-19 years","20-24 years","25-29 years","30-34 years","35-39 years","40-44 years","Total")

    rename (F J L M O) (employed unemployed laborforce notinlf grandtotal)
    destring employed unemployed laborforce notinlf grandtotal, replace force

    keep year A employed unemployed laborforce notinlf grandtotal
    append using `partc'.dta
    gen sex = "f"

    append using `males'.dta

    gen `lgavar' = `i'
    sort `lgavar' year
    merge m:1 `lgavar' using `lga'.dta
    drop _merge

    save "$interim/Y/T2433/2006/cob`i'.dta", replace
}

**********************************************************************
* PART 2: Pivot cob<i>.dta to wide variables {status}_{sex}_{age},
*          collapse to LGA-year level, save as long<i>.dta per LGA
*          (no shared accumulating file — safe to re-run)
**********************************************************************
cd "$interim/Y/T2433/2006"

local lgavar "LGA2006"

forvalues i = 1(1)671 {

    use cob`i', clear

    * Variable naming: {status}_{sex}_{age_code}
    *   status: employed / unemployed / laborforce (total labour force) / notinlf (not in LF) /
    *             grandtotal (grand total row)
    *   age_code: 1519/2024/2529/3034/3539/4044 (5-year bands, 15-44) / ageall (all-ages column total)
    gen employed_m_1519   = employed if A=="15-19 years" & sex=="m"
    gen employed_m_2024   = employed if A=="20-24 years" & sex=="m"
    gen employed_m_2529   = employed if A=="25-29 years" & sex=="m"
    gen employed_m_3034   = employed if A=="30-34 years" & sex=="m"
    gen employed_m_3539   = employed if A=="35-39 years" & sex=="m"
    gen employed_m_4044   = employed if A=="40-44 years" & sex=="m"
    gen employed_m_ageall = employed if A=="Total" & sex=="m"

    gen employed_f_1519   = employed if A=="15-19 years" & sex=="f"
    gen employed_f_2024   = employed if A=="20-24 years" & sex=="f"
    gen employed_f_2529   = employed if A=="25-29 years" & sex=="f"
    gen employed_f_3034   = employed if A=="30-34 years" & sex=="f"
    gen employed_f_3539   = employed if A=="35-39 years" & sex=="f"
    gen employed_f_4044   = employed if A=="40-44 years" & sex=="f"
    gen employed_f_ageall = employed if A=="Total" & sex=="f"

    gen unemployed_m_1519   = unemployed if A=="15-19 years" & sex=="m"
    gen unemployed_m_2024   = unemployed if A=="20-24 years" & sex=="m"
    gen unemployed_m_2529   = unemployed if A=="25-29 years" & sex=="m"
    gen unemployed_m_3034   = unemployed if A=="30-34 years" & sex=="m"
    gen unemployed_m_3539   = unemployed if A=="35-39 years" & sex=="m"
    gen unemployed_m_4044   = unemployed if A=="40-44 years" & sex=="m"
    gen unemployed_m_ageall = unemployed if A=="Total" & sex=="m"

    gen unemployed_f_1519   = unemployed if A=="15-19 years" & sex=="f"
    gen unemployed_f_2024   = unemployed if A=="20-24 years" & sex=="f"
    gen unemployed_f_2529   = unemployed if A=="25-29 years" & sex=="f"
    gen unemployed_f_3034   = unemployed if A=="30-34 years" & sex=="f"
    gen unemployed_f_3539   = unemployed if A=="35-39 years" & sex=="f"
    gen unemployed_f_4044   = unemployed if A=="40-44 years" & sex=="f"
    gen unemployed_f_ageall = unemployed if A=="Total" & sex=="f"

    gen laborforce_m_1519   = laborforce if A=="15-19 years" & sex=="m"
    gen laborforce_m_2024   = laborforce if A=="20-24 years" & sex=="m"
    gen laborforce_m_2529   = laborforce if A=="25-29 years" & sex=="m"
    gen laborforce_m_3034   = laborforce if A=="30-34 years" & sex=="m"
    gen laborforce_m_3539   = laborforce if A=="35-39 years" & sex=="m"
    gen laborforce_m_4044   = laborforce if A=="40-44 years" & sex=="m"
    gen laborforce_m_ageall = laborforce if A=="Total" & sex=="m"

    gen laborforce_f_1519   = laborforce if A=="15-19 years" & sex=="f"
    gen laborforce_f_2024   = laborforce if A=="20-24 years" & sex=="f"
    gen laborforce_f_2529   = laborforce if A=="25-29 years" & sex=="f"
    gen laborforce_f_3034   = laborforce if A=="30-34 years" & sex=="f"
    gen laborforce_f_3539   = laborforce if A=="35-39 years" & sex=="f"
    gen laborforce_f_4044   = laborforce if A=="40-44 years" & sex=="f"
    gen laborforce_f_ageall = laborforce if A=="Total" & sex=="f"

    gen notinlf_m_1519   = notinlf if A=="15-19 years" & sex=="m"
    gen notinlf_m_2024   = notinlf if A=="20-24 years" & sex=="m"
    gen notinlf_m_2529   = notinlf if A=="25-29 years" & sex=="m"
    gen notinlf_m_3034   = notinlf if A=="30-34 years" & sex=="m"
    gen notinlf_m_3539   = notinlf if A=="35-39 years" & sex=="m"
    gen notinlf_m_4044   = notinlf if A=="40-44 years" & sex=="m"
    gen notinlf_m_ageall = notinlf if A=="Total" & sex=="m"

    gen notinlf_f_1519   = notinlf if A=="15-19 years" & sex=="f"
    gen notinlf_f_2024   = notinlf if A=="20-24 years" & sex=="f"
    gen notinlf_f_2529   = notinlf if A=="25-29 years" & sex=="f"
    gen notinlf_f_3034   = notinlf if A=="30-34 years" & sex=="f"
    gen notinlf_f_3539   = notinlf if A=="35-39 years" & sex=="f"
    gen notinlf_f_4044   = notinlf if A=="40-44 years" & sex=="f"
    gen notinlf_f_ageall = notinlf if A=="Total" & sex=="f"

    gen grandtotal_m_1519   = grandtotal if A=="15-19 years" & sex=="m"
    gen grandtotal_m_2024   = grandtotal if A=="20-24 years" & sex=="m"
    gen grandtotal_m_2529   = grandtotal if A=="25-29 years" & sex=="m"
    gen grandtotal_m_3034   = grandtotal if A=="30-34 years" & sex=="m"
    gen grandtotal_m_3539   = grandtotal if A=="35-39 years" & sex=="m"
    gen grandtotal_m_4044   = grandtotal if A=="40-44 years" & sex=="m"
    gen grandtotal_m_ageall = grandtotal if A=="Total" & sex=="m"

    gen grandtotal_f_1519   = grandtotal if A=="15-19 years" & sex=="f"
    gen grandtotal_f_2024   = grandtotal if A=="20-24 years" & sex=="f"
    gen grandtotal_f_2529   = grandtotal if A=="25-29 years" & sex=="f"
    gen grandtotal_f_3034   = grandtotal if A=="30-34 years" & sex=="f"
    gen grandtotal_f_3539   = grandtotal if A=="35-39 years" & sex=="f"
    gen grandtotal_f_4044   = grandtotal if A=="40-44 years" & sex=="f"
    gen grandtotal_f_ageall = grandtotal if A=="Total" & sex=="f"

    drop employed unemployed laborforce notinlf grandtotal A sex

    collapse (max) ///
        employed_m_1519 employed_m_2024 employed_m_2529 employed_m_3034 employed_m_3539 employed_m_4044 employed_m_ageall ///
        employed_f_1519 employed_f_2024 employed_f_2529 employed_f_3034 employed_f_3539 employed_f_4044 employed_f_ageall ///
        unemployed_m_1519 unemployed_m_2024 unemployed_m_2529 unemployed_m_3034 unemployed_m_3539 unemployed_m_4044 unemployed_m_ageall ///
        unemployed_f_1519 unemployed_f_2024 unemployed_f_2529 unemployed_f_3034 unemployed_f_3539 unemployed_f_4044 unemployed_f_ageall ///
        laborforce_m_1519 laborforce_m_2024 laborforce_m_2529 laborforce_m_3034 laborforce_m_3539 laborforce_m_4044 laborforce_m_ageall ///
        laborforce_f_1519 laborforce_f_2024 laborforce_f_2529 laborforce_f_3034 laborforce_f_3539 laborforce_f_4044 laborforce_f_ageall ///
        notinlf_m_1519 notinlf_m_2024 notinlf_m_2529 notinlf_m_3034 notinlf_m_3539 notinlf_m_4044 notinlf_m_ageall ///
        notinlf_f_1519 notinlf_f_2024 notinlf_f_2529 notinlf_f_3034 notinlf_f_3539 notinlf_f_4044 notinlf_f_ageall ///
        grandtotal_m_1519 grandtotal_m_2024 grandtotal_m_2529 grandtotal_m_3034 grandtotal_m_3539 grandtotal_m_4044 grandtotal_m_ageall ///
        grandtotal_f_1519 grandtotal_f_2024 grandtotal_f_2529 grandtotal_f_3034 grandtotal_f_3539 grandtotal_f_4044 grandtotal_f_ageall, ///
        by(year `lgavar' lga_info)

    save "long`i'.dta", replace
}

local files ""
forvalues i = 1(1)671 {
    capture confirm file "long`i'.dta"
    if !_rc local files "`files' long`i'.dta"
}

local first : word 1 of `files'
local rest : list files - first

use "`first'", clear
append using `rest'
save "T24_2006_long.dta", replace

**********************************************************************
* PART 3: Aggregate age groups, merge LGAFINAL21 concordance, save
**********************************************************************
use "T24_2006_long.dta", clear

local lgavar "LGA2006"

preserve
    import excel using "$raw/LGAFINAL_ALL_2021H.xlsx", sheet("`lgavar'") first clear
    sort `lgavar'
    tempfile lgacode
    save `lgacode'.dta, replace
restore

merge m:1 `lgavar' using `lgacode'.dta
tab _merge
keep if _merge==3
drop _merge

* collapse by LGAFINAL21 to handle n:1 LGA concordance merges (counts sum)
collapse (sum) ///
    employed_m_1519 employed_m_2024 employed_m_2529 employed_m_3034 employed_m_3539 employed_m_4044 employed_m_ageall ///
    employed_f_1519 employed_f_2024 employed_f_2529 employed_f_3034 employed_f_3539 employed_f_4044 employed_f_ageall ///
    unemployed_m_1519 unemployed_m_2024 unemployed_m_2529 unemployed_m_3034 unemployed_m_3539 unemployed_m_4044 unemployed_m_ageall ///
    unemployed_f_1519 unemployed_f_2024 unemployed_f_2529 unemployed_f_3034 unemployed_f_3539 unemployed_f_4044 unemployed_f_ageall ///
    laborforce_m_1519 laborforce_m_2024 laborforce_m_2529 laborforce_m_3034 laborforce_m_3539 laborforce_m_4044 laborforce_m_ageall ///
    laborforce_f_1519 laborforce_f_2024 laborforce_f_2529 laborforce_f_3034 laborforce_f_3539 laborforce_f_4044 laborforce_f_ageall ///
    notinlf_m_1519 notinlf_m_2024 notinlf_m_2529 notinlf_m_3034 notinlf_m_3539 notinlf_m_4044 notinlf_m_ageall ///
    notinlf_f_1519 notinlf_f_2024 notinlf_f_2529 notinlf_f_3034 notinlf_f_3539 notinlf_f_4044 notinlf_f_ageall ///
    grandtotal_m_1519 grandtotal_m_2024 grandtotal_m_2529 grandtotal_m_3034 grandtotal_m_3539 grandtotal_m_4044 grandtotal_m_ageall ///
    grandtotal_f_1519 grandtotal_f_2024 grandtotal_f_2529 grandtotal_f_3034 grandtotal_f_3539 grandtotal_f_4044 grandtotal_f_ageall, ///
    by(LGAFINAL21 year)

isid LGAFINAL21 year
tab year

order LGAFINAL21 year
sort LGAFINAL21 year

* Re-apply variable labels after collapse (collapse drops them)
* {status}: employed, unemployed, laborforce (total labour force),
*             notinlf (not in labour force), grandtotal (grand total row)
* {age}: 1519-4044 = 5-year age bands 15-44; ageall = all-ages column total
label var employed_m_1519   "Employed, male, age 15-19 (count)"
label var employed_m_2024   "Employed, male, age 20-24 (count)"
label var employed_m_2529   "Employed, male, age 25-29 (count)"
label var employed_m_3034   "Employed, male, age 30-34 (count)"
label var employed_m_3539   "Employed, male, age 35-39 (count)"
label var employed_m_4044   "Employed, male, age 40-44 (count)"
label var employed_m_ageall "Employed, male, all ages (column total) (count)"

label var employed_f_1519   "Employed, female, age 15-19 (count)"
label var employed_f_2024   "Employed, female, age 20-24 (count)"
label var employed_f_2529   "Employed, female, age 25-29 (count)"
label var employed_f_3034   "Employed, female, age 30-34 (count)"
label var employed_f_3539   "Employed, female, age 35-39 (count)"
label var employed_f_4044   "Employed, female, age 40-44 (count)"
label var employed_f_ageall "Employed, female, all ages (column total) (count)"

label var unemployed_m_1519   "Unemployed, male, age 15-19 (count)"
label var unemployed_m_2024   "Unemployed, male, age 20-24 (count)"
label var unemployed_m_2529   "Unemployed, male, age 25-29 (count)"
label var unemployed_m_3034   "Unemployed, male, age 30-34 (count)"
label var unemployed_m_3539   "Unemployed, male, age 35-39 (count)"
label var unemployed_m_4044   "Unemployed, male, age 40-44 (count)"
label var unemployed_m_ageall "Unemployed, male, all ages (column total) (count)"

label var unemployed_f_1519   "Unemployed, female, age 15-19 (count)"
label var unemployed_f_2024   "Unemployed, female, age 20-24 (count)"
label var unemployed_f_2529   "Unemployed, female, age 25-29 (count)"
label var unemployed_f_3034   "Unemployed, female, age 30-34 (count)"
label var unemployed_f_3539   "Unemployed, female, age 35-39 (count)"
label var unemployed_f_4044   "Unemployed, female, age 40-44 (count)"
label var unemployed_f_ageall "Unemployed, female, all ages (column total) (count)"

label var laborforce_m_1519   "Total labour force, male, age 15-19 (count)"
label var laborforce_m_2024   "Total labour force, male, age 20-24 (count)"
label var laborforce_m_2529   "Total labour force, male, age 25-29 (count)"
label var laborforce_m_3034   "Total labour force, male, age 30-34 (count)"
label var laborforce_m_3539   "Total labour force, male, age 35-39 (count)"
label var laborforce_m_4044   "Total labour force, male, age 40-44 (count)"
label var laborforce_m_ageall "Total labour force, male, all ages (column total) (count)"

label var laborforce_f_1519   "Total labour force, female, age 15-19 (count)"
label var laborforce_f_2024   "Total labour force, female, age 20-24 (count)"
label var laborforce_f_2529   "Total labour force, female, age 25-29 (count)"
label var laborforce_f_3034   "Total labour force, female, age 30-34 (count)"
label var laborforce_f_3539   "Total labour force, female, age 35-39 (count)"
label var laborforce_f_4044   "Total labour force, female, age 40-44 (count)"
label var laborforce_f_ageall "Total labour force, female, all ages (column total) (count)"

label var notinlf_m_1519   "Not in labour force, male, age 15-19 (count)"
label var notinlf_m_2024   "Not in labour force, male, age 20-24 (count)"
label var notinlf_m_2529   "Not in labour force, male, age 25-29 (count)"
label var notinlf_m_3034   "Not in labour force, male, age 30-34 (count)"
label var notinlf_m_3539   "Not in labour force, male, age 35-39 (count)"
label var notinlf_m_4044   "Not in labour force, male, age 40-44 (count)"
label var notinlf_m_ageall "Not in labour force, male, all ages (column total) (count)"

label var notinlf_f_1519   "Not in labour force, female, age 15-19 (count)"
label var notinlf_f_2024   "Not in labour force, female, age 20-24 (count)"
label var notinlf_f_2529   "Not in labour force, female, age 25-29 (count)"
label var notinlf_f_3034   "Not in labour force, female, age 30-34 (count)"
label var notinlf_f_3539   "Not in labour force, female, age 35-39 (count)"
label var notinlf_f_4044   "Not in labour force, female, age 40-44 (count)"
label var notinlf_f_ageall "Not in labour force, female, all ages (column total) (count)"

label var grandtotal_m_1519   "Grand total, male, age 15-19 (count)"
label var grandtotal_m_2024   "Grand total, male, age 20-24 (count)"
label var grandtotal_m_2529   "Grand total, male, age 25-29 (count)"
label var grandtotal_m_3034   "Grand total, male, age 30-34 (count)"
label var grandtotal_m_3539   "Grand total, male, age 35-39 (count)"
label var grandtotal_m_4044   "Grand total, male, age 40-44 (count)"
label var grandtotal_m_ageall "Grand total, male (count)"

label var grandtotal_f_1519   "Grand total, female, age 15-19 (count)"
label var grandtotal_f_2024   "Grand total, female, age 20-24 (count)"
label var grandtotal_f_2529   "Grand total, female, age 25-29 (count)"
label var grandtotal_f_3034   "Grand total, female, age 30-34 (count)"
label var grandtotal_f_3539   "Grand total, female, age 35-39 (count)"
label var grandtotal_f_4044   "Grand total, female, age 40-44 (count)"
label var grandtotal_f_ageall "Grand total, female (count)"

save "$data/ABS_T24_2006census.dta", replace
