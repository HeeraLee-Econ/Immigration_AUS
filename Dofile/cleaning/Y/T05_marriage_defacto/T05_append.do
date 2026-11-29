**********************************************************************
* Created by Heera Lee
* Purpose: append T01 and construct variables for analysis
**********************************************************************
clear all
	global main "/Users/ihuila/Research/AUS_immigration"
	global raw "${main}/Data raw"
	global data "${main}/Data cleaned"
	global interim "${main}/Data interim"
	global final "${main}/Data final"
**********************************************************************
use "$data/ABS_T05_2006census.dta", clear 
append using "$data/ABS_T05_2021census.dta"

drop if LGAFINAL21 == 1120 | LGAFINAL21 == 2079 | LGAFINAL21 == 4069 | LGAFINAL21==9001 // 지방정부 없는 미편입지역, 혹은 원주민 소유 원격지, 해외령 

tab year // 496 * 6, 1996~2021

**********************************************************************
* 1. 연령 구간별 인원수 합산 (계산용, 최종 저장 안 함)
**********************************************************************
*----- 20-34 -----
gen married_m_2034    = married_m_2024    + married_m_2529    + married_m_3034
gen married_f_2034    = married_f_2024    + married_f_2529    + married_f_3034
gen defacto_m_2034    = defacto_m_2024    + defacto_m_2529    + defacto_m_3034
gen defacto_f_2034    = defacto_f_2024    + defacto_f_2529    + defacto_f_3034
gen totpop_m_2034     = totpop_m_2024     + totpop_m_2529     + totpop_m_3034
gen totpop_f_2034     = totpop_f_2024     + totpop_f_2529     + totpop_f_3034

*----- 20-39 -----
gen married_m_2039    = married_m_2024    + married_m_2529    + married_m_3034    + married_m_3539
gen married_f_2039    = married_f_2024    + married_f_2529    + married_f_3034    + married_f_3539

gen defacto_m_2039    = defacto_m_2024    + defacto_m_2529    + defacto_m_3034    + defacto_m_3539
gen defacto_f_2039    = defacto_f_2024    + defacto_f_2529    + defacto_f_3034    + defacto_f_3539
gen totpop_m_2039     = totpop_m_2024     + totpop_m_2529     + totpop_m_3034     + totpop_m_3539
gen totpop_f_2039     = totpop_f_2024     + totpop_f_2529     + totpop_f_3034     + totpop_f_3539

*----- 25-39 -----
gen married_m_2539    = married_m_2529    + married_m_3034    + married_m_3539
gen married_f_2539    = married_f_2529    + married_f_3034    + married_f_3539

gen defacto_m_2539    = defacto_m_2529    + defacto_m_3034    + defacto_m_3539
gen defacto_f_2539    = defacto_f_2529    + defacto_f_3034    + defacto_f_3539

gen totpop_m_2539     = totpop_m_2529     + totpop_m_3034     + totpop_m_3539
gen totpop_f_2539     = totpop_f_2529     + totpop_f_3034     + totpop_f_3539

**********************************************************************
* 2. share/비율 변수
*    법정혼, 사실혼, 둘 합(partnered), 미혼 비중 / 결혼시장 성비(미혼남/미혼여)
*    / 해당 연령 인구 비중, 남녀 비중
**********************************************************************
*----- 20-34 -----
gen marriedshare_2034        = (married_m_2034 + married_f_2034) / (totpop_m_2034 + totpop_f_2034)
gen marriedmaleshare_2034    = married_m_2034 / totpop_m_2034
gen marriedfemaleshare_2034  = married_f_2034 / totpop_f_2034
gen defactoshare_2034        = (defacto_m_2034 + defacto_f_2034) / (totpop_m_2034 + totpop_f_2034)
gen defactomaleshare_2034    = defacto_m_2034 / totpop_m_2034
gen defactofemaleshare_2034  = defacto_f_2034 / totpop_f_2034

gen share_2034               = (totpop_m_2034 + totpop_f_2034) / (totpop_m_ageall + totpop_f_ageall)
gen maleshare_2034           = totpop_m_2034 / (totpop_m_2034 + totpop_f_2034)
gen femaleshare_2034         = totpop_f_2034 / (totpop_m_2034 + totpop_f_2034)

*----- 20-39 -----
gen marriedshare_2039        = (married_m_2039 + married_f_2039) / (totpop_m_2039 + totpop_f_2039)
gen marriedmaleshare_2039    = married_m_2039 / totpop_m_2039
gen marriedfemaleshare_2039  = married_f_2039 / totpop_f_2039
gen defactoshare_2039        = (defacto_m_2039 + defacto_f_2039) / (totpop_m_2039 + totpop_f_2039)
gen defactomaleshare_2039    = defacto_m_2039 / totpop_m_2039
gen defactofemaleshare_2039  = defacto_f_2039 / totpop_f_2039

gen share_2039               = (totpop_m_2039 + totpop_f_2039) / (totpop_m_ageall + totpop_f_ageall)
gen maleshare_2039           = totpop_m_2039 / (totpop_m_2039 + totpop_f_2039)
gen femaleshare_2039         = totpop_f_2039 / (totpop_m_2039 + totpop_f_2039)

*----- 25-39 -----
gen marriedshare_2539        = (married_m_2539 + married_f_2539) / (totpop_m_2539 + totpop_f_2539)
gen marriedmaleshare_2539    = married_m_2539 / totpop_m_2539
gen marriedfemaleshare_2539  = married_f_2539 / totpop_f_2539
gen defactoshare_2539        = (defacto_m_2539 + defacto_f_2539) / (totpop_m_2539 + totpop_f_2539)
gen defactomaleshare_2539    = defacto_m_2539 / totpop_m_2539
gen defactofemaleshare_2539  = defacto_f_2539 / totpop_f_2539

gen share_2539               = (totpop_m_2539 + totpop_f_2539) / (totpop_m_ageall + totpop_f_ageall)
gen maleshare_2539           = totpop_m_2539 / (totpop_m_2539 + totpop_f_2539)
gen femaleshare_2539         = totpop_f_2539 / (totpop_m_2539 + totpop_f_2539)

**********************************************************************
* 3. share/비율 변수만 남기기 (인원수 변수 drop)
**********************************************************************
keep LGAFINAL21 year ///
    marriedshare_2034 marriedmaleshare_2034 marriedfemaleshare_2034 ///
    defactoshare_2034 defactomaleshare_2034 defactofemaleshare_2034 ///
    share_2034 maleshare_2034 femaleshare_2034 ///
    marriedshare_2039 marriedmaleshare_2039 marriedfemaleshare_2039 ///
    defactoshare_2039 defactomaleshare_2039 defactofemaleshare_2039 ///
    share_2039 maleshare_2039 femaleshare_2039 ///
    marriedshare_2539 marriedmaleshare_2539 marriedfemaleshare_2539 ///
    defactoshare_2539 defactomaleshare_2539 defactofemaleshare_2539 ///
    share_2539 maleshare_2539 femaleshare_2539
	
**********************************************************************
* 5. 체크: share 변수가 0-1 범위인지 (성비 sexratio_*는 제외)
**********************************************************************
ds *share_*
local sharevars `r(varlist)'

foreach v of local sharevars {
    summarize `v', meanonly
    di as text "`v': min=" %6.4f r(min) "  max=" %6.4f r(max)

    count if (`v' > 1 | `v' < 0) & !missing(`v')
    if r(N) > 0 {
        di as error ">>> `v' has `r(N)' obs outside [0,1]"
    }
}

save "$data/ABS_T05_total.dta", replace
