***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia
* File   : T22_from2006.do
* Purpose: Parse ABS Census T22 (Education by Sex) for LGA-year education attainment panel;
*          2006 census (contains years 1996, 2001, 2006)
* Input  : Data raw/[census year]/<lga_id>.xls/xlsx
*          Data raw/LGAFINAL_ALL_2021H.xlsx (LGA concordance)
* Output : Data cleaned/ABS_T22_2006census.dta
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
* PART 1: Combine T22a (males) and T22b (females) for each of 671 LGAs, save as cob<i>.dta
*          (long format: year x sex x education category)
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
        di as error "SKIP: T22 2006 i=`i' (xls/xlsx not found/locked)"
        continue
    }

    * read LGA label from row 2 (T 22a sheet)
    capture noisily import excel using `i'.`ext', sheet("T 22a") clear
    if _rc {
        di as error "SKIP: T22 2006 i=`i' (T 22a sheet not found)"
        continue
    }
    keep A
    keep in 2
    ren A lga_info
    gen `lgavar' = `i'
    tempfile lga
    save `lga'.dta, replace

    * ---- T 22a: MALES — three year blocks (1996, 2001, 2006) ----
    import excel using `i'.`ext', sheet("T 22a") clear
    keep A B C D K

    gen year = .
    replace year = 1996 if B=="1996 CENSUS - MALES"
    replace year = 2001 if B=="2001 CENSUS - MALES"
    replace year = 2006 if B=="2006 CENSUS - MALES"
    forvalues r = 1/30 {
        replace year = year[_n-1] if missing(year) & _n>1
    }

    replace A = strtrim(A)
    gen rownum = _n
    gen istotal = (A=="Total")
    bysort year (rownum): gen occurrence_num = sum(istotal)

    gen keep_row = 0
    replace keep_row = 1 if inlist(A, "Postgraduate Degree","Graduate Diploma and Graduate Certificate", ///
        "Bachelor Degree","Advanced Diploma and Diploma")
    replace keep_row = 1 if istotal==1 & occurrence_num==2
    keep if keep_row==1

    gen catcode = ""
    replace catcode = "postgrad"   if A=="Postgraduate Degree"
    replace catcode = "graddip"    if A=="Graduate Diploma and Graduate Certificate"
    replace catcode = "bachelor"   if A=="Bachelor Degree"
    replace catcode = "advdip"     if A=="Advanced Diploma and Diploma"
    replace catcode = "grandtotal" if istotal==1 & occurrence_num==2

    rename (B C D K) (v1519 v2024 v2534 vageall)
    destring v1519 v2024 v2534 vageall, replace force

    keep year catcode v1519 v2024 v2534 vageall
    gen sex = "m"

    tempfile sheeta
    save `sheeta'.dta, replace

    * ---- T 22b: FEMALES — three year blocks (1996, 2001, 2006) ----
    import excel using `i'.`ext', sheet("T 22b") clear
    keep A B C D K

    gen year = .
    replace year = 1996 if B=="1996 CENSUS - FEMALES"
    replace year = 2001 if B=="2001 CENSUS - FEMALES"
    replace year = 2006 if B=="2006 CENSUS - FEMALES"
    forvalues r = 1/30 {
        replace year = year[_n-1] if missing(year) & _n>1
    }

    replace A = strtrim(A)
    gen rownum = _n
    gen istotal = (A=="Total")
    bysort year (rownum): gen occurrence_num = sum(istotal)

    gen keep_row = 0
    replace keep_row = 1 if inlist(A, "Postgraduate Degree","Graduate Diploma and Graduate Certificate", ///
        "Bachelor Degree","Advanced Diploma and Diploma")
    replace keep_row = 1 if istotal==1 & occurrence_num==2
    keep if keep_row==1

    gen catcode = ""
    replace catcode = "postgrad"   if A=="Postgraduate Degree"
    replace catcode = "graddip"    if A=="Graduate Diploma and Graduate Certificate"
    replace catcode = "bachelor"   if A=="Bachelor Degree"
    replace catcode = "advdip"     if A=="Advanced Diploma and Diploma"
    replace catcode = "grandtotal" if istotal==1 & occurrence_num==2

    rename (B C D K) (v1519 v2024 v2534 vageall)
    destring v1519 v2024 v2534 vageall, replace force

    keep year catcode v1519 v2024 v2534 vageall
    gen sex = "f"

    append using `sheeta'.dta

    gen `lgavar' = `i'
    sort `lgavar' year
    merge m:1 `lgavar' using `lga'.dta
    drop _merge

    save "$interim/Y/T2231/2006/cob`i'.dta", replace
}

**********************************************************************
* PART 2: Pivot cob<i>.dta to wide variables {edu_level}_{sex}_{age},
*          collapse to LGA-year level, save as long<i>.dta per LGA
*          (no shared accumulating file — safe to re-run)
**********************************************************************
cd "$interim/Y/T2231/2006"

local lgavar "LGA2006"

forvalues i = 1(1)671 {

    use cob`i', clear

    * Variable naming: {edu_level}_{sex}_{age_code}
    *   edu_level: postgrad / graddip / bachelor / advdip (bachelor-level and above, 4 categories) / grandtotal (all education levels)
    *   age_code: 1519/2024/2534 (as in raw data) / ageall (all-ages column total for that education level)
    gen postgrad_m_1519   = v1519   if catcode=="postgrad" & sex=="m"
    gen postgrad_m_2024   = v2024   if catcode=="postgrad" & sex=="m"
    gen postgrad_m_2534   = v2534   if catcode=="postgrad" & sex=="m"
    gen postgrad_m_ageall = vageall if catcode=="postgrad" & sex=="m"

    gen postgrad_f_1519   = v1519   if catcode=="postgrad" & sex=="f"
    gen postgrad_f_2024   = v2024   if catcode=="postgrad" & sex=="f"
    gen postgrad_f_2534   = v2534   if catcode=="postgrad" & sex=="f"
    gen postgrad_f_ageall = vageall if catcode=="postgrad" & sex=="f"

    gen graddip_m_1519   = v1519   if catcode=="graddip" & sex=="m"
    gen graddip_m_2024   = v2024   if catcode=="graddip" & sex=="m"
    gen graddip_m_2534   = v2534   if catcode=="graddip" & sex=="m"
    gen graddip_m_ageall = vageall if catcode=="graddip" & sex=="m"

    gen graddip_f_1519   = v1519   if catcode=="graddip" & sex=="f"
    gen graddip_f_2024   = v2024   if catcode=="graddip" & sex=="f"
    gen graddip_f_2534   = v2534   if catcode=="graddip" & sex=="f"
    gen graddip_f_ageall = vageall if catcode=="graddip" & sex=="f"

    gen bachelor_m_1519   = v1519   if catcode=="bachelor" & sex=="m"
    gen bachelor_m_2024   = v2024   if catcode=="bachelor" & sex=="m"
    gen bachelor_m_2534   = v2534   if catcode=="bachelor" & sex=="m"
    gen bachelor_m_ageall = vageall if catcode=="bachelor" & sex=="m"

    gen bachelor_f_1519   = v1519   if catcode=="bachelor" & sex=="f"
    gen bachelor_f_2024   = v2024   if catcode=="bachelor" & sex=="f"
    gen bachelor_f_2534   = v2534   if catcode=="bachelor" & sex=="f"
    gen bachelor_f_ageall = vageall if catcode=="bachelor" & sex=="f"

    gen advdip_m_1519   = v1519   if catcode=="advdip" & sex=="m"
    gen advdip_m_2024   = v2024   if catcode=="advdip" & sex=="m"
    gen advdip_m_2534   = v2534   if catcode=="advdip" & sex=="m"
    gen advdip_m_ageall = vageall if catcode=="advdip" & sex=="m"

    gen advdip_f_1519   = v1519   if catcode=="advdip" & sex=="f"
    gen advdip_f_2024   = v2024   if catcode=="advdip" & sex=="f"
    gen advdip_f_2534   = v2534   if catcode=="advdip" & sex=="f"
    gen advdip_f_ageall = vageall if catcode=="advdip" & sex=="f"

    gen grandtotal_m_1519   = v1519   if catcode=="grandtotal" & sex=="m"
    gen grandtotal_m_2024   = v2024   if catcode=="grandtotal" & sex=="m"
    gen grandtotal_m_2534   = v2534   if catcode=="grandtotal" & sex=="m"
    gen grandtotal_m_ageall = vageall if catcode=="grandtotal" & sex=="m"

    gen grandtotal_f_1519   = v1519   if catcode=="grandtotal" & sex=="f"
    gen grandtotal_f_2024   = v2024   if catcode=="grandtotal" & sex=="f"
    gen grandtotal_f_2534   = v2534   if catcode=="grandtotal" & sex=="f"
    gen grandtotal_f_ageall = vageall if catcode=="grandtotal" & sex=="f"

    drop v1519 v2024 v2534 vageall catcode sex

    collapse (max) ///
        postgrad_m_1519 postgrad_m_2024 postgrad_m_2534 postgrad_m_ageall ///
        postgrad_f_1519 postgrad_f_2024 postgrad_f_2534 postgrad_f_ageall ///
        graddip_m_1519 graddip_m_2024 graddip_m_2534 graddip_m_ageall ///
        graddip_f_1519 graddip_f_2024 graddip_f_2534 graddip_f_ageall ///
        bachelor_m_1519 bachelor_m_2024 bachelor_m_2534 bachelor_m_ageall ///
        bachelor_f_1519 bachelor_f_2024 bachelor_f_2534 bachelor_f_ageall ///
        advdip_m_1519 advdip_m_2024 advdip_m_2534 advdip_m_ageall ///
        advdip_f_1519 advdip_f_2024 advdip_f_2534 advdip_f_ageall ///
        grandtotal_m_1519 grandtotal_m_2024 grandtotal_m_2534 grandtotal_m_ageall ///
        grandtotal_f_1519 grandtotal_f_2024 grandtotal_f_2534 grandtotal_f_ageall, ///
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
save "T22_2006_long.dta", replace
**********************************************************************
* PART 3: Aggregate age groups, merge LGAFINAL21 concordance, save
**********************************************************************
use "T22_2006_long.dta", clear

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
    postgrad_m_1519 postgrad_m_2024 postgrad_m_2534 postgrad_m_ageall ///
    postgrad_f_1519 postgrad_f_2024 postgrad_f_2534 postgrad_f_ageall ///
    graddip_m_1519 graddip_m_2024 graddip_m_2534 graddip_m_ageall ///
    graddip_f_1519 graddip_f_2024 graddip_f_2534 graddip_f_ageall ///
    bachelor_m_1519 bachelor_m_2024 bachelor_m_2534 bachelor_m_ageall ///
    bachelor_f_1519 bachelor_f_2024 bachelor_f_2534 bachelor_f_ageall ///
    advdip_m_1519 advdip_m_2024 advdip_m_2534 advdip_m_ageall ///
    advdip_f_1519 advdip_f_2024 advdip_f_2534 advdip_f_ageall ///
    grandtotal_m_1519 grandtotal_m_2024 grandtotal_m_2534 grandtotal_m_ageall ///
    grandtotal_f_1519 grandtotal_f_2024 grandtotal_f_2534 grandtotal_f_ageall, ///
    by(LGAFINAL21 year)

isid LGAFINAL21 year
tab year

order LGAFINAL21 year
sort LGAFINAL21 year

* Re-apply variable labels after collapse (collapse drops them)
* {edu_level}: postgrad = postgraduate degree, graddip = graduate diploma/certificate, bachelor = bachelor degree, advdip = advanced diploma/diploma
*             (these 4 = bachelor-level and above); grandtotal = all education levels (usable as denominator)
* {age}: 1519/2024/2534 = age bands as in raw data; ageall = all-ages column total for that education level
label var postgrad_m_1519   "Postgraduate degree, male, age 15-19 (count)"
label var postgrad_m_2024   "Postgraduate degree, male, age 20-24 (count)"
label var postgrad_m_2534   "Postgraduate degree, male, age 25-34 (count)"
label var postgrad_m_ageall "Postgraduate degree, male, all ages (column total) (count)"

label var postgrad_f_1519   "Postgraduate degree, female, age 15-19 (count)"
label var postgrad_f_2024   "Postgraduate degree, female, age 20-24 (count)"
label var postgrad_f_2534   "Postgraduate degree, female, age 25-34 (count)"
label var postgrad_f_ageall "Postgraduate degree, female, all ages (column total) (count)"

label var graddip_m_1519   "Graduate diploma/certificate, male, age 15-19 (count)"
label var graddip_m_2024   "Graduate diploma/certificate, male, age 20-24 (count)"
label var graddip_m_2534   "Graduate diploma/certificate, male, age 25-34 (count)"
label var graddip_m_ageall "Graduate diploma/certificate, male, all ages (column total) (count)"

label var graddip_f_1519   "Graduate diploma/certificate, female, age 15-19 (count)"
label var graddip_f_2024   "Graduate diploma/certificate, female, age 20-24 (count)"
label var graddip_f_2534   "Graduate diploma/certificate, female, age 25-34 (count)"
label var graddip_f_ageall "Graduate diploma/certificate, female, all ages (column total) (count)"

label var bachelor_m_1519   "Bachelor degree, male, age 15-19 (count)"
label var bachelor_m_2024   "Bachelor degree, male, age 20-24 (count)"
label var bachelor_m_2534   "Bachelor degree, male, age 25-34 (count)"
label var bachelor_m_ageall "Bachelor degree, male, all ages (column total) (count)"

label var bachelor_f_1519   "Bachelor degree, female, age 15-19 (count)"
label var bachelor_f_2024   "Bachelor degree, female, age 20-24 (count)"
label var bachelor_f_2534   "Bachelor degree, female, age 25-34 (count)"
label var bachelor_f_ageall "Bachelor degree, female, all ages (column total) (count)"

label var advdip_m_1519   "Advanced diploma/diploma, male, age 15-19 (count)"
label var advdip_m_2024   "Advanced diploma/diploma, male, age 20-24 (count)"
label var advdip_m_2534   "Advanced diploma/diploma, male, age 25-34 (count)"
label var advdip_m_ageall "Advanced diploma/diploma, male, all ages (column total) (count)"

label var advdip_f_1519   "Advanced diploma/diploma, female, age 15-19 (count)"
label var advdip_f_2024   "Advanced diploma/diploma, female, age 20-24 (count)"
label var advdip_f_2534   "Advanced diploma/diploma, female, age 25-34 (count)"
label var advdip_f_ageall "Advanced diploma/diploma, female, all ages (column total) (count)"

label var grandtotal_m_1519   "Grand total (all education levels), male, age 15-19 (count)"
label var grandtotal_m_2024   "Grand total (all education levels), male, age 20-24 (count)"
label var grandtotal_m_2534   "Grand total (all education levels), male, age 25-34 (count)"
label var grandtotal_m_ageall "Grand total (all education levels and all ages), male (count)"

label var grandtotal_f_1519   "Grand total (all education levels), female, age 15-19 (count)"
label var grandtotal_f_2024   "Grand total (all education levels), female, age 20-24 (count)"
label var grandtotal_f_2534   "Grand total (all education levels), female, age 25-34 (count)"
label var grandtotal_f_ageall "Grand total (all education levels and all ages), female (count)"

save "$data/ABS_T22_2006census.dta", replace
