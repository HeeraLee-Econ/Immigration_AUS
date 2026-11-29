***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia
* File   : T33_from2021.do
* Purpose: Parse ABS Census T33 (Labor Force by Sex) for LGA-year employment status panel;
*          2021 census (contains years 2011, 2016, 2021)
* Input  : Data raw/[census year]/<lga_id>.xls/xlsx
*          Data raw/LGAFINAL_ALL_2021H.xlsx (LGA concordance)
* Output : Data cleaned/ABS_T33_2021census.dta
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

local ext    "xlsx"
local lgavar "LGA2021"
local nfiles = 547

**********************************************************************
* PART 1: Extract labor force rows from T33a (males) and T33b (females) for each of 547 LGAs
*          saves one cob<i>.dta per LGA (long: year x sex x age group)
**********************************************************************
cd "$raw/2021"

forvalues i = 1/`nfiles' {

    * all 2021 files are .xlsx; just check existence
    capture confirm file "`i'.`ext'"
    if _rc {
        di as error "SKIP: T33 2021 i=`i' (`i'.`ext' not found/locked)"
        continue
    }

    * read LGA label from row 2 (T33a sheet)
    capture noisily import excel using `i'.`ext', sheet("T33a") clear
    if _rc {
        di as error "SKIP: T33 2021 i=`i' (T33a sheet not found)"
        continue
    }
    keep A
    keep in 2
    ren A lga_info
    gen `lgavar' = `i'
    tempfile lga
    save `lga'.dta, replace

    * ---- T33a: MALES — three year blocks (2011, 2016, 2021) ----
    import excel using `i'.`ext', sheet("T33a") clear
    keep A B F J K L N

    gen year = .
    replace year = 2011 if B=="2011 CENSUS - MALES"
    replace year = 2016 if B=="2016 CENSUS - MALES"
    replace year = 2021 if B=="2021 CENSUS - MALES"
    forvalues r = 1/30 {
        replace year = year[_n-1] if missing(year) & _n>1
    }

    keep if inlist(A, "15-19 years","20-24 years","25-29 years","30-34 years","35-39 years","40-44 years","Total")

    rename (F J K L N) (employed unemployed laborforce notinlf grandtotal)
    destring employed unemployed laborforce notinlf grandtotal, replace force

    keep year A employed unemployed laborforce notinlf grandtotal
    gen sex = "m"

    tempfile sheeta
    save `sheeta'.dta, replace

    * ---- T33b: FEMALES — three year blocks (2011, 2016, 2021) ----
    import excel using `i'.`ext', sheet("T33b") clear
    keep A B F J K L N

    gen year = .
    replace year = 2011 if B=="2011 CENSUS - FEMALES"
    replace year = 2016 if B=="2016 CENSUS - FEMALES"
    replace year = 2021 if B=="2021 CENSUS - FEMALES"
    forvalues r = 1/30 {
        replace year = year[_n-1] if missing(year) & _n>1
    }

    keep if inlist(A, "15-19 years","20-24 years","25-29 years","30-34 years","35-39 years","40-44 years","Total")

    rename (F J K L N) (employed unemployed laborforce notinlf grandtotal)
    destring employed unemployed laborforce notinlf grandtotal, replace force

    keep year A employed unemployed laborforce notinlf grandtotal
    gen sex = "f"

    append using `sheeta'.dta

    gen `lgavar' = `i'
    sort `lgavar' year
    merge m:1 `lgavar' using `lga'.dta
    drop _merge

    save "$interim/Y/T2433/2021/cob`i'.dta", replace
}

**********************************************************************
* PART 2: Pivot cob<i>.dta to wide variables {status}_{sex}_{age},
*          collapse to LGA-year level, save as long<i>.dta per LGA
*          (no shared accumulating file — safe to re-run)
**********************************************************************
cd "$interim/Y/T2433/2021"

local lgavar "LGA2021"

forvalues i = 1(1)547 {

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
forvalues i = 1(1)547 {
    capture confirm file "long`i'.dta"
    if !_rc local files "`files' long`i'.dta"
}

local first : word 1 of `files'
local rest : list files - first

use "`first'", clear
append using `rest'
save "T33_2021_long.dta", replace

**********************************************************************
* PART 3: Aggregate age groups, merge LGAFINAL21 concordance, save
**********************************************************************
use "T33_2021_long.dta", clear

local lgavar "LGA2021"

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

save "$data/ABS_T33_2021census.dta", replace
