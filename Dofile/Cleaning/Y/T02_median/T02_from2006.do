***********************************************************************
* Which Origins Drive Estimates of Immigration's Employment Effects? Evidence from Australia
* File   : T02_from2006.do
* Purpose: Parse ABS Census T02 (Ancestry by Sex) for LGA-year ancestry composition panel;
*          2006 census (contains years 1996, 2001, 2006)
* Input  : Data raw/[census year]/<lga_id>.xls/xlsx
*          Data raw/LGAFINAL_ALL_2021H.xlsx (LGA concordance)
* Output : Data cleaned/ABS_T02_2006census.dta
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

local sheet  "T 02"
local lgavar "LGA2006"
local nfiles = 671

capture mkdir "$interim/Y/T02"
capture mkdir "$interim/Y/T02/2006"

**********************************************************************
* PART 1: Extract median columns from left and right blocks, standardize labels, save as cob<i>.dta for 671 LGAs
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
        di as error "SKIP: T02 2006 i=`i' (xls/xlsx not found/locked)"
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

    * left block: A = row label, B/C/D = 1996/2001/2006
    import excel using `i'.`ext', sheet("`sheet'") clear
    keep if A=="Median age of persons" | A=="Median individual income ($/weekly)" | ///
            A=="Median family income ($/weekly)" | A=="Median household income ($/weekly)"
    keep A B C D
    rename (B C D) (val_1996 val_2001 val_2006)
    destring val_1996 val_2001 val_2006, replace force
    tempfile leftblk
    save `leftblk'.dta, replace

    * right block: F = row label, G/H/I = 1996/2001/2006 — reshape to match left block and append
    import excel using `i'.`ext', sheet("`sheet'") clear
    keep if F=="Median housing loan repayment ($/monthly)" | F=="Median rent ($/weekly)" | ///
            F=="Average number of persons per bedroom" | F=="Average household size"
    keep F G H I
    ren F A
    rename (G H I) (val_1996 val_2001 val_2006)
    destring val_1996 val_2001 val_2006, replace force

    append using `leftblk'.dta

    * standardize row labels to a consistent naming convention (based on 2006 wording)
    replace A = "med_age"          if A=="Median age of persons"
    replace A = "med_inc_pers"     if A=="Median individual income ($/weekly)"
    replace A = "med_inc_fam"      if A=="Median family income ($/weekly)"
    replace A = "med_inc_hh"       if A=="Median household income ($/weekly)"
    replace A = "med_mortgage"     if A=="Median housing loan repayment ($/monthly)"
    replace A = "med_rent"         if A=="Median rent ($/weekly)"
    replace A = "avg_pers_bedroom" if A=="Average number of persons per bedroom"
    replace A = "avg_hh_size"      if A=="Average household size"

    gen `lgavar' = `i'
    sort `lgavar'
    merge m:1 `lgavar' using `lga'.dta
    drop _merge

    save "$interim/Y/T02/2006/cob`i'.dta", replace
}

**********************************************************************
* PART 2: Reshape cob<i>.dta to long format and create one variable per standard label; append across LGAs
*          save as long<i>.dta per LGA (no shared accumulating file — safe to re-run)
**********************************************************************
cd "$interim/Y/T02/2006"

local lgavar "LGA2006"
local nfiles = 671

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
save "T02_2006_long.dta", replace
*********************************************************************
* PART 3: Aggregate age groups, merge LGAFINAL21 concordance, save
**********************************************************************
use "T02_2006_long.dta" ,clear 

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

/*
* Merge in total population (totpop) from ABS_T01_2006census.dta for median weighting
preserve
    use "$interim/Y/T01/2006/T01_2006_long.dta", clear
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

save "$data/ABS_T02_2006census.dta", replace 
