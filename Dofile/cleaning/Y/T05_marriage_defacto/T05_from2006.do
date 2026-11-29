**********************************************************************
* Created by Heera Lee
* Purpose: T05(Marital Status by Age by Sex) -> 지역-연도 패널
*          2006 census (1996, 2001, 2006 년도 정보 포함)
*        T05: registered marriage, de facto marriage, not married (cf. marriage)
**********************************************************************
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

capture mkdir "$interim/ABS"
capture mkdir "$interim/ABS/Y/T05"
capture mkdir "$interim/ABS/Y/T05/2006"

* 긁어올 연령대 + Total (가로 라벨)
local agelabels `" "15-19 years" "20-24 years" "25-29 years" "30-34 years" "35-39 years" "Total" "'

**********************************************************************
* PART 1: 671개 LGA 원자료 -> T05a(1996,2001) + T05b(2006) 합쳐서 cob`i'.dta 저장
**********************************************************************
cd "$raw/2006"

forvalues i = 1/`nfiles' {

    * 2006 폴더는 확장자가 xls/xlsx로 섞여있어서 둘 다 확인
    local ext ""
    capture confirm file "`i'.xls"
    if !_rc local ext "xls"
    else {
        capture confirm file "`i'.xlsx"
        if !_rc local ext "xlsx"
    }
    if "`ext'"=="" {
        di as error "SKIP: T05 2006 i=`i' (xls/xlsx not found/locked)"
        continue
    }

    * LGA 라벨 한 줄 (T 05a 기준)
    capture noisily import excel using `i'.`ext', sheet("T 05a") clear
    if _rc {
        di as error "SKIP: T05 2006 i=`i' (T 05a sheet not found)"
        continue
    }
    keep A
    keep in 2
    ren A lga_info
    gen `lgavar' = `i'
    tempfile lga
    save `lga'.dta, replace

    * ---- T 05a: 1996 + 2001 두 연도블록 ----
    import excel using `i'.`ext', sheet("T 05a") clear
    keep A B C E F H I K L  

    gen year = .
    replace year = 1996 if B=="1996 CENSUS"
    replace year = 2001 if B=="2001 CENSUS"
    forvalues r = 1/30 {
        replace year = year[_n-1] if missing(year) & _n>1
    }

    keep if inlist(A, "15-19 years","20-24 years","25-29 years","30-34 years","35-39 years","Total")

    rename (B C) (married_m married_f)
	rename (E F) (defacto_m defacto_f)
    rename (H I) (notmarried_m notmarried_f)
    rename (K L) (totpop_m totpop_f)
    destring married_m married_f defacto_m defacto_f notmarried_f notmarried_m totpop_m totpop_f, replace force

    tempfile parta
    save `parta'.dta, replace

    * ---- T 05b: 2006 한 연도블록 ----
    import excel using `i'.`ext', sheet("T 05b") clear
    keep  A B C E F H I K L  

    gen year = .
    replace year = 2006 if B=="2006 CENSUS"
    forvalues r = 1/30 {
        replace year = year[_n-1] if missing(year) & _n>1
    }

    keep if inlist(A, "15-19 years","20-24 years","25-29 years","30-34 years","35-39 years","Total")

    rename (B C) (married_m married_f)
	rename (E F) (defacto_m defacto_f)
    rename (H I) (notmarried_m notmarried_f)
    rename (K L) (totpop_m totpop_f)
    destring married_m married_f defacto_m defacto_f notmarried_f notmarried_m totpop_m totpop_f, replace force

    append using `parta'.dta

    gen `lgavar' = `i'
    sort `lgavar' year
    merge m:1 `lgavar' using `lga'.dta
    drop _merge

    save "$interim/ABS/Y/T05/2006/cob`i'.dta", replace
}

**********************************************************************
* PART 2: cob`i'.dta -> 연령대별로 가로(wide)변수 생성, 지역-연도 단위로 collapse
*          지역별로 long`i'.dta에 각자 저장 (공유 누적파일 없음 -> 재실행 안전)
**********************************************************************
cd "$interim/ABS/Y/T05/2006"

local lgavar "LGA2006"
	
forvalues i = 1(1)671 {

    use cob`i', clear

    * 변수명 규칙: {혼인상태}_{성별}_{연령코드}
    *   혼인상태: married(기혼) / nevermarried(미혼) / totpop(원자료의 "가로" Total 컬럼그룹 = 혼인상태 전체합)
    *   연령코드: 1519~3539(5세단위) / ageall(원자료의 "세로" Total 행 = 해당 혼인상태의 전연령 합)
    gen married_m_1519   = married_m if A=="15-19 years"
    gen married_m_2024   = married_m if A=="20-24 years"
    gen married_m_2529   = married_m if A=="25-29 years"
    gen married_m_3034   = married_m if A=="30-34 years"
    gen married_m_3539   = married_m if A=="35-39 years"
    gen married_m_ageall = married_m if A=="Total"

    gen married_f_1519   = married_f if A=="15-19 years"
    gen married_f_2024   = married_f if A=="20-24 years"
    gen married_f_2529   = married_f if A=="25-29 years"
    gen married_f_3034   = married_f if A=="30-34 years"
    gen married_f_3539   = married_f if A=="35-39 years"
    gen married_f_ageall = married_f if A=="Total"
	
	gen defacto_m_1519   = defacto_m if A=="15-19 years"
    gen defacto_m_2024   = defacto_m if A=="20-24 years"
    gen defacto_m_2529   = defacto_m if A=="25-29 years"
    gen defacto_m_3034   = defacto_m if A=="30-34 years"
    gen defacto_m_3539   = defacto_m if A=="35-39 years"
    gen defacto_m_ageall = defacto_m if A=="Total"

	gen defacto_f_1519   = defacto_f if A=="15-19 years"
    gen defacto_f_2024   = defacto_f if A=="20-24 years"
    gen defacto_f_2529   = defacto_f if A=="25-29 years"
    gen defacto_f_3034   = defacto_f if A=="30-34 years"
    gen defacto_f_3539   = defacto_f if A=="35-39 years"
    gen defacto_f_ageall = defacto_f if A=="Total"
	
    gen notmarried_m_1519   = notmarried_m if A=="15-19 years"
    gen notmarried_m_2024   = notmarried_m if A=="20-24 years"
    gen notmarried_m_2529   = notmarried_m if A=="25-29 years"
    gen notmarried_m_3034   = notmarried_m if A=="30-34 years"
    gen notmarried_m_3539   = notmarried_m if A=="35-39 years"
    gen notmarried_m_ageall = notmarried_m if A=="Total"

    gen notmarried_f_1519   = notmarried_f if A=="15-19 years"
    gen notmarried_f_2024   = notmarried_f if A=="20-24 years"
    gen notmarried_f_2529   = notmarried_f if A=="25-29 years"
    gen notmarried_f_3034   = notmarried_f if A=="30-34 years"
    gen notmarried_f_3539   = notmarried_f if A=="35-39 years"
    gen notmarried_f_ageall = notmarried_f if A=="Total"

    gen totpop_m_1519   = totpop_m if A=="15-19 years"
    gen totpop_m_2024   = totpop_m if A=="20-24 years"
    gen totpop_m_2529   = totpop_m if A=="25-29 years"
    gen totpop_m_3034   = totpop_m if A=="30-34 years"
    gen totpop_m_3539   = totpop_m if A=="35-39 years"
    gen totpop_m_ageall = totpop_m if A=="Total" // From sheet T05 

    gen totpop_f_1519   = totpop_f if A=="15-19 years"
    gen totpop_f_2024   = totpop_f if A=="20-24 years"
    gen totpop_f_2529   = totpop_f if A=="25-29 years"
    gen totpop_f_3034   = totpop_f if A=="30-34 years"
    gen totpop_f_3539   = totpop_f if A=="35-39 years"
    gen totpop_f_ageall = totpop_f if A=="Total" // From sheet T05 

    drop defacto_m defacto_f married_m married_f notmarried_m notmarried_f totpop_m totpop_f

    collapse (max) ///
        married_m_1519 married_m_2024 married_m_2529 married_m_3034 married_m_3539 married_m_ageall ///
        married_f_1519 married_f_2024 married_f_2529 married_f_3034 married_f_3539 married_f_ageall ///
		defacto_m_1519 defacto_m_2024 defacto_m_2529 defacto_m_3034 defacto_m_3539 defacto_m_ageall ///
        defacto_f_1519 defacto_f_2024 defacto_f_2529 defacto_f_3034 defacto_f_3539 defacto_f_ageall ///
        notmarried_m_1519 notmarried_m_2024 notmarried_m_2529 notmarried_m_3034 notmarried_m_3539 notmarried_m_ageall ///
        notmarried_f_1519 notmarried_f_2024 notmarried_f_2529 notmarried_f_3034 notmarried_f_3539 notmarried_f_ageall ///
        totpop_m_1519 totpop_m_2024 totpop_m_2529 totpop_m_3034 totpop_m_3539 totpop_m_ageall ///
        totpop_f_1519 totpop_f_2024 totpop_f_2529 totpop_f_3034 totpop_f_3539 totpop_f_ageall, ///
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
save "T05_2006_long.dta", replace

**********************************************************************
* PART 3: LGAFINAL21 크로스워크 머지(한 번만) + 최종 저장
**********************************************************************
use "T05_2006_long.dta", clear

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

* n:1 지역통폐합 있을 수 있어 사람 수(count)라서 합산으로 마무리
collapse (sum) ///
        married_m_1519 married_m_2024 married_m_2529 married_m_3034 married_m_3539 married_m_ageall ///
        married_f_1519 married_f_2024 married_f_2529 married_f_3034 married_f_3539 married_f_ageall ///
		defacto_m_1519 defacto_m_2024 defacto_m_2529 defacto_m_3034 defacto_m_3539 defacto_m_ageall ///
        defacto_f_1519 defacto_f_2024 defacto_f_2529 defacto_f_3034 defacto_f_3539 defacto_f_ageall ///
        notmarried_m_1519 notmarried_m_2024 notmarried_m_2529 notmarried_m_3034 notmarried_m_3539 notmarried_m_ageall ///
        notmarried_f_1519 notmarried_f_2024 notmarried_f_2529 notmarried_f_3034 notmarried_f_3539 notmarried_f_ageall ///
        totpop_m_1519 totpop_m_2024 totpop_m_2529 totpop_m_3034 totpop_m_3539 totpop_m_ageall ///
        totpop_f_1519 totpop_f_2024 totpop_f_2529 totpop_f_3034 totpop_f_3539 totpop_f_ageall, ///
    by(LGAFINAL21 year)

isid LGAFINAL21 year
tab year

order LGAFINAL21 year
sort LGAFINAL21 year

save "$data/ABS_T05_2006census.dta", replace
