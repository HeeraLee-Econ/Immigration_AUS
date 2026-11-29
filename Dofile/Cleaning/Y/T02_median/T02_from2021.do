***********************************************************************
* Which Origins Drive Estimates of Immigration's Employment Effects? Evidence from Australia
* File   : T02_from2021.do
* Purpose: Parse ABS Census T02 (Ancestry by Sex) for LGA-year ancestry composition panel;
*          2021 census (contains years 2011, 2016, 2021)
* Input  : Data raw/[census year]/<lga_id>.xls/xlsx
*          Data raw/LGAFINAL_ALL_2021H.xlsx (LGA concordance)
* Output : Data cleaned/ABS_T02_2021census.dta
*          Data interim/Y/T02/
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all
	global main "/ENTER_YOUR_PROJECT_PATH"
	global raw "${main}/Data raw"
	global data "${main}/Data cleaned"
	global interim "${main}/Data interim"
	global final "${main}/Data final"
**********************************************************************
set more off

local sheet  "T02"
local ext    "xlsx"
local lgavar "LGA2021"
local nfiles = 547

capture mkdir "$interim/Y/T02"
capture mkdir "$interim/Y/T02/2021"

**********************************************************************
* PART 1: Extract median columns from left and right blocks, standardize labels, save as cob<i>.dta for 547 LGAs
**********************************************************************
cd "$raw/2021"

forvalues i = 1/`nfiles' {

    * all 2021 files are .xlsx; just check existence
    capture confirm file "`i'.`ext'"
    if _rc {
        di as error "SKIP: T02 2021 i=`i' (`i'.`ext' not found/locked)"
        continue
    }

        * read LGA label from row 2
    import excel using `i'.`ext', sheet("`sheet'") clear
    keep A
    keep in 2
    ren A lga_info
    gen `lgavar' = `i'
    tempfile lga
    save `lga'.dta, replace

    * left block: A = row label, B/C/D = 2011/2016/2021
    import excel using `i'.`ext', sheet("`sheet'") clear
    keep if A=="Median age of persons" | A=="Median total personal income ($/weekly)" | ///
            A=="Median total family income ($/weekly)" | A=="Median total household income ($/weekly)"
    keep A B C D
    rename (B C D) (val_2011 val_2016 val_2021)
    destring val_2011 val_2016 val_2021, replace force
    tempfile leftblk
    save `leftblk'.dta, replace

    * right block: F = row label, G/H/I = 2011/2016/2021 — reshape to match left block and append
    import excel using `i'.`ext', sheet("`sheet'") clear
    keep if F=="Median mortgage repayment ($/monthly)" | F=="Median rent ($/weekly)(a)" | ///
            F=="Average number of persons per bedroom" | F=="Average household size"
    keep F G H I
    ren F A
    rename (G H I) (val_2011 val_2016 val_2021)
    destring val_2011 val_2016 val_2021, replace force

    append using `leftblk'.dta

    * standardize row labels to a consistent naming convention (based on 2021 wording)
    replace A = "med_age"          if A=="Median age of persons"
    replace A = "med_inc_pers"     if A=="Median total personal income ($/weekly)"
    replace A = "med_inc_fam"      if A=="Median total family income ($/weekly)"
    replace A = "med_inc_hh"       if A=="Median total household income ($/weekly)"
    replace A = "med_mortgage"     if A=="Median mortgage repayment ($/monthly)"
    replace A = "med_rent"         if A=="Median rent ($/weekly)(a)"
    replace A = "avg_pers_bedroom" if A=="Average number of persons per bedroom"
    replace A = "avg_hh_size"      if A=="Average household size"

    gen `lgavar' = `i'
    sort `lgavar'
    merge m:1 `lgavar' using `lga'.dta
    drop _merge

    save "$interim/Y/T02/2021/cob`i'.dta", replace
}

**********************************************************************
* PART 2: Reshape cob<i>.dta to long format and create one variable per standard label; append across LGAs
*          save as long<i>.dta per LGA (no shared accumulating file — safe to re-run)
**********************************************************************
cd "$interim/Y/T02/2021"

local lgavar "LGA2021"
local nfiles = 547

forvalues i = 1/`nfiles' {

    capture confirm file "cob`i'.dta"
    if _rc continue

    use cob`i', clear

   reshape long val_, i(A) j(year)

    gen med_age          = val_ if A=="med_age"
    gen med_inc_pers     = val_ if A=="med_inc_pers"
    gen med_inc_fam      = val_ if A=="med_inc_fam"
    gen med_inc_hh       = val_ if A=="med_inc_hh"
    gen med_mortgage     = val_ if A=="med_mortgage"
    gen med_rent         = val_ if A=="med_rent"
    gen avg_pers_bedroom = val_ if A=="avg_pers_bedroom"
    gen avg_hh_size      = val_ if A=="avg_hh_size"

	drop val_* 
    collapse (max) med_age med_inc_pers med_inc_fam med_inc_hh ///
        med_mortgage med_rent avg_pers_bedroom avg_hh_size, ///
        by(year `lgavar' lga_info)

    save "long`i'.dta", replace
}


local files ""
forvalues i = 1/`nfiles' {
    capture confirm file "long`i'.dta"
    if !_rc local files "`files' long`i'.dta"
}

local first : word 1 of `files'
local rest : list files - first

use "`first'", clear
append using `rest'
save "T02_2021_long.dta", replace
*********************************************************************
* PART 3: Aggregate age groups, merge LGAFINAL21 concordance, save
**********************************************************************
use "T02_2021_long.dta" ,clear 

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

/*
* Merge in total population (totpop) from ABS_T01_2021census.dta for median weighting
preserve
    use "$interim/Y/T01/2021/T01_2021_long.dta", clear
    keep `lgavar' year totpop
    tempfile poplink
    save `poplink'.dta, replace
restore

merge m:1 `lgavar' year using `poplink'.dta
keep if _merge==3
drop _merge
*/

// median measures: use collapse (mean) to aggregate across concordance LGAs
collapse (mean) med_age med_inc_pers med_inc_fam med_inc_hh ///
    med_mortgage med_rent avg_pers_bedroom avg_hh_size, ///
    by(LGAFINAL21 year)

isid LGAFINAL21 year 
tab year 

save "$data/ABS_T02_2021census.dta", replace 
