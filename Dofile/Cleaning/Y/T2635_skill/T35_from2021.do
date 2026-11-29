***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia
* File   : T35_from2021.do
* Purpose: Parse ABS Census T35 (Occupation by Sex) for LGA-year skill composition panel;
*          2021 census (contains years 2011, 2016, 2021)
* Input  : Data raw/[census year]/<lga_id>.xls/xlsx
*          Data raw/LGAFINAL_ALL_2021H.xlsx (LGA concordance)
* Output : Data cleaned/ABS_T35_2021census.dta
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

local sheet  "T35"
local ext    "xlsx"
local lgavar "LGA2021"
local nfiles = 547

**********************************************************************
* PART 1: Extract relevant rows from 547 raw LGA Excel files and save as cob<i>.dta
**********************************************************************
cd "$raw/2021"

forvalues i = 1/`nfiles' {

    * all 2021 files are .xlsx; just check existence
    capture confirm file "`i'.`ext'"
    if _rc {
        di as error "SKIP: T35 2021 i=`i' (`i'.`ext' not found/locked)"
        continue
    }

        * read LGA label from row 2
    capture noisily import excel using `i'.`ext', sheet("`sheet'") clear
    if _rc {
        di as error "SKIP: T35 2021 i=`i' (`sheet' sheet not found)"
        continue
    }
    keep A
    keep in 2
    ren A lga_info
    gen `lgavar' = `i'
    tempfile lga
    save `lga'.dta, replace

    * read data rows by label value (skip "Inadequately described/Not stated")
    import excel using `i'.`ext', sheet("`sheet'") clear
    keep if A=="Managers" | A=="Professionals" | A=="Technicians and trades workers" | ///
            A=="Community and personal service workers" | A=="Clerical and administrative workers" | ///
            A=="Sales workers" | A=="Machinery operators and drivers" | A=="Labourers" | A=="Total"
    keep A B C F G J K
    destring B C F G J K, replace force

    * B/C = 2011 (M/F), F/G = 2016 (M/F), J/K = 2021 (M/F) (column layout verified against raw sheets)
    rename (B C) (male_2011 female_2011)
    rename (F G) (male_2016 female_2016)
    rename (J K) (male_2021 female_2021)

    gen `lgavar' = `i'
    sort `lgavar'
    merge m:1 `lgavar' using `lga'.dta
    drop _merge

    save "$interim/Y/T2635/2021/cob`i'.dta", replace
}

**********************************************************************
* PART 2: Reshape cob<i>.dta to long, append across LGAs, pivot to wide by occupation category,
*          collapse to LGA-year level, save as long<i>.dta per LGA
*          (no shared accumulating file — safe to re-run)
**********************************************************************
cd "$interim/Y/T2635/2021"

local lgavar "LGA2021"

forvalues i = 1(1)547 {

    use cob`i', clear

    reshape long male_ female_, i(A) j(year)

    * Variable naming: {occupation}_{sex} (T35 has no age breakdown)
    gen managers_m       = male_   if A=="Managers"
    gen managers_f       = female_ if A=="Managers"
    gen professionals_m  = male_   if A=="Professionals"
    gen professionals_f  = female_ if A=="Professionals"
    gen techtrades_m     = male_   if A=="Technicians and trades workers"
    gen techtrades_f     = female_ if A=="Technicians and trades workers"
    gen comservice_m     = male_   if A=="Community and personal service workers"
    gen comservice_f     = female_ if A=="Community and personal service workers"
    gen clerical_m       = male_   if A=="Clerical and administrative workers"
    gen clerical_f       = female_ if A=="Clerical and administrative workers"
    gen sales_m          = male_   if A=="Sales workers"
    gen sales_f          = female_ if A=="Sales workers"
    gen machinery_m      = male_   if A=="Machinery operators and drivers"
    gen machinery_f      = female_ if A=="Machinery operators and drivers"
    gen labourers_m      = male_   if A=="Labourers"
    gen labourers_f      = female_ if A=="Labourers"
    gen total_m          = male_   if A=="Total"
    gen total_f          = female_ if A=="Total"

    drop male_ female_ A

    collapse (max) ///
        managers_m managers_f professionals_m professionals_f ///
        techtrades_m techtrades_f comservice_m comservice_f ///
        clerical_m clerical_f sales_m sales_f ///
        machinery_m machinery_f labourers_m labourers_f ///
        total_m total_f, ///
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
save "T35_2021_long.dta", replace

**********************************************************************
* PART 3: Aggregate age groups, merge LGAFINAL21 concordance, save
**********************************************************************
use "T35_2021_long.dta", clear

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
    managers_m managers_f professionals_m professionals_f ///
    techtrades_m techtrades_f comservice_m comservice_f ///
    clerical_m clerical_f sales_m sales_f ///
    machinery_m machinery_f labourers_m labourers_f ///
    total_m total_f, ///
    by(LGAFINAL21 year)

isid LGAFINAL21 year
tab year

order LGAFINAL21 year
sort LGAFINAL21 year

save "$data/ABS_T35_2021census.dta", replace
