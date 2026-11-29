***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia
* File   : T01_from2021.do
* Purpose: Parse ABS Census T01 (Selected Person Characteristics) for LGA-year population/age panel;
*          2021 census (contains years 2011, 2016, 2021)
*          Labor force variables are in T33; this file covers age and total population only
* Input  : Data raw/[census year]/<lga_id>.xls/xlsx
*          Data raw/LGAFINAL_ALL_2021H.xlsx (LGA concordance)
* Output : Data cleaned/ABS_T01_2021census.dta
*          Data interim/Y/T01/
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

local sheet  "T01"
local ext    "xlsx"
local lgavar "LGA2021"
local nfiles = 547

capture mkdir "$interim/Y/T01"
capture mkdir "$interim/Y/T01/2021"

**********************************************************************
* PART 1: Extract relevant rows from 547 raw LGA Excel files and save as cob<i>.dta
**********************************************************************
cd "$raw/2021"

forvalues i = 1(1)547 {

    * all 2021 files are .xlsx; just check existence
    capture confirm file "`i'.`ext'"
    if _rc {
        di as error "SKIP: T01 2021 i=`i' (`i'.`ext' not found/locked)"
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

        * read data rows by label value (row position varies across files)
    import excel using `i'.`ext', sheet("`sheet'") clear
    keep if A=="Total persons(a)" | A=="0-4 years" | A=="5-14 years" | ///
            A=="15-19 years" | A=="20-24 years" | A=="25-34 years" | A=="35-44 years" | ///
            A=="45-54 years" | A=="55-64 years" | A=="65-74 years" | A=="75-84 years" | ///
            A=="85 years and over"
    keep A B C D F G H J K L
    destring B C D F G H J K L, replace force

    * B/C/D = 2011, F/G/H = 2016, J/K/L = 2021 (column layout verified against raw sheets)
    rename (B C D) (male_2011 female_2011 persons_2011)
    rename (F G H) (male_2016 female_2016 persons_2016)
    rename (J K L) (male_2021 female_2021 persons_2021)

    gen `lgavar' = `i'
    sort `lgavar'
    merge m:1 `lgavar' using `lga'.dta
    drop _merge

    save "$interim/Y/T01/2021/cob`i'.dta", replace
}
**********************************************************************
* PART 2: Reshape cob<i>.dta to long format and append across LGAs
* (run Part 1 and Part 2 together before Part 3)
**********************************************************************
cd "$interim/Y/T01/2021"

local lgavar "LGA2021"

forvalues i = 1(1)547 {

    use cob`i', clear

    reshape long male_ female_ persons_, i(A) j(year)

    gen totpop   = persons_ if A=="Total persons(a)"
    gen tot_mpop = male_    if A=="Total persons(a)"
    gen tot_fpop = female_  if A=="Total persons(a)"

    local labels `" "15-19 years" "20-24 years" "25-34 years" "35-44 years" "45-54 years" "55-64 years" "65-74 years" "75-84 years" "85 years and over" "'

	gen pop = persons_ if A== "Total persons(a)"
	gen ma_pop = male_ if A== "Total persons(a)"
	gen fe_pop = female_ if A== "Total persons(a)"
	
	gen pop1 = persons_ if A == "15-19 years" //15-19 
	gen pop2 = persons_ if A == "20-24 years" //20-24
	gen pop3 = persons_ if A == "25-34 years" //25-34
	gen pop4 = persons_ if A == "35-44 years" //35-44
	gen pop5 = persons_ if A == "45-54 years" //45-54
	gen pop6 = persons_ if A == "55-64 years" //55-64
	gen pop7 = persons_ if A == "65-74 years" // 65-74
	gen pop8 = persons_ if A == "75-84 years" // 75-84 
	gen pop9 = persons_ if A == "85 years and over" // 85 + 
	
	gen mpop1 = male_ if A == "15-19 years" //15-19 
	gen mpop2 = male_ if A == "20-24 years" //20-24
	gen mpop3 = male_ if A == "25-34 years" //25-34
	gen mpop4 = male_ if A == "35-44 years" //35-44
	gen mpop5 = male_ if A == "45-54 years" //45-54
	gen mpop6 = male_ if A == "55-64 years" //55-64 
	gen mpop7 = male_ if A == "65-74 years" //65-74
	gen mpop8 = male_ if A == "75-84 years" //75-84 
	gen mpop9 = male_ if A == "85 years and over" // 85+ 
	
	gen fpop1 = female_ if A == "15-19 years" //15-19 
	gen fpop2 = female_ if A == "20-24 years" //20-24
	gen fpop3 = female_ if A == "25-34 years" //25-34
	gen fpop4 = female_ if A == "35-44 years" //35-44
	gen fpop5 = female_ if A == "45-54 years" //45-54
	gen fpop6 = female_ if A == "55-64 years" //55-64 
	gen fpop7 = female_ if A == "65-74 years" //65-74
	gen fpop8 = female_ if A == "75-84 years" //75-84 
	gen fpop9 = female_ if A == "85 years and over" // 85+ 

	drop female_* male_* persons_* 
	
    collapse (max) totpop tot_mpop tot_fpop ///
        pop1 pop2 pop3 pop4 pop5 pop6 pop7 pop8 pop9 ///
        mpop1 mpop2 mpop3 mpop4 mpop5 mpop6 mpop7 mpop8 mpop9 ///
        fpop1 fpop2 fpop3 fpop4 fpop5 fpop6 fpop7 fpop8 fpop9, ///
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
save "T01_2021_long.dta", replace
**********************************************************************
* PART 3: Aggregate age groups (15-64, 65+, 15+), merge LGAFINAL21 concordance, save
**********************************************************************
use "T01_2021_long.dta", clear

local lgavar "LGA2021"

gen popfifold  = pop1+pop2+pop3+pop4+pop5+pop6
gen mpopfifold = mpop1+mpop2+mpop3+mpop4+mpop5+mpop6
gen fpopfifold = fpop1+fpop2+fpop3+fpop4+fpop5+fpop6

gen popold  = pop7+pop8+pop9
gen mpopold = mpop7+mpop8+mpop9
gen fpopold = fpop7+fpop8+fpop9

gen popfifteen  = popfifold + popold
gen mpopfifteen = mpopfifold + mpopold
gen fpopfifteen = fpopfifold + fpopold

drop pop1 pop2 pop3 pop4 pop5 pop6 pop7 pop8 pop9 ///
     mpop1 mpop2 mpop3 mpop4 mpop5 mpop6 mpop7 mpop8 mpop9 ///
     fpop1 fpop2 fpop3 fpop4 fpop5 fpop6 fpop7 fpop8 fpop9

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

* collapse by LGAFINAL21 to handle n:1 LGA concordance merges
collapse (sum) totpop tot_mpop tot_fpop popfifteen mpopfifteen fpopfifteen ///
    popold mpopold fpopold popfifold mpopfifold fpopfifold, by(LGAFINAL21 year)

isid LGAFINAL21 year
tab year

order LGAFINAL21 year
sort LGAFINAL21 year

save "$data/ABS_T01_2021census.dta", replace
