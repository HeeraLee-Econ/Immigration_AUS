***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment?
* File   : ABS_test_longdiff.do
* Purpose: IV diagnostics and robustness tests for the long-difference
*          specification: first stage, pre-trend, balance, leave-one-out
* Input  : Data final/ABS_XY_final.dta
* Output : Output/tables (via esttab)
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main "/ENTER_YOUR_PROJECT_PATH"
global raw "${main}/Data raw"
global data "${main}/Data cleaned"
global interim "${main}/Data interim"
global final "${main}/Data final"
global output "${main}/Output"
use "$final/ABS_XY_final.dta", clear

sort LGAFINAL21 year 
order LGAFINAL21 year 

/*
OLS 
xi: reg ~  i.state $control , vce(cluster LGAFINAL21) 

state fixed effects, 
control, 
clustered SE 
----------------------------------
2SLS 
xi: ivreg2 (X=Z) i.state $control, cluster(LGAFINAL21) robust first 

state fixed effects, 
control, 
clustered SE, 
*/

gen sample1 = 1 if year==2021 
   
global ld_demo   oldshare_01  bachshare_01 
       
xtset LGAFINAL21 year
global tag    "longdiff"
global P      "ld_"
global X      "ldXit"
global Z      "ldZit"
global S      "sample1"
global ctrl   "$ld_demo"
global yfe    "i.state"
global ivcmd  "xi: ivreg2"
global ivopt  "cluster(LGAFINAL21) robust first"
global olscmd "xi: reg"
global olsopt "vce(cluster LGAFINAL21)"
global olslab "Panel A. OLS (long difference, 2001-2021)"
global ivlab  "Panel B. 2SLS (long difference, 2001-2021)"
global fscmd  "xi: reg"
global fsopt  "vce(cluster LGAFINAL21)"
global vnote  `""Long difference: 2021 minus 2001, cross-section of 496 LGAs." "All columns include state fixed effects; period and LGA fixed effects are not applicable." "Controls: 2001 elderly population share and college graduate share." "Standard errors clustered at the LGA level (one observation per LGA, so equivalent to heteroskedasticity-robust standard errors)." "*** p<0.01, ** p<0.05, * p<0.1""'

cd "$output/Table2"
capture log close
log using "$output/Log/Test_${tag}.smcl", replace

global estopt  `"keep($X) coeflabels($X "Immigration share") b(%9.3f) se(%9.3f) star(* 0.10 ** 0.05 *** 0.01) nogap nonotes"'
global ivstat  `"stats(cdf widstat arf arfp N, labels("C-D F-stat" "K-P F-stat" "A-R F-stat" "A-R p-value" "Observations") fmt(%9.3f %9.3f %9.3f %9.3f %9.0fc))"'
global olsstat `"stats(N, labels("Observations") fmt(%9.0fc))"'

local ylist unemp_ratet highsk_share1t midsk_share1t lowsk_share1t
**********************************************************************
* Table 6: Reduced form: 2001-2021 change on the instrument
**********************************************************************
global rfopt `"keep($Z) coeflabels($Z "Instrument") b(%9.3f) se(%9.3f) star(* 0.10 ** 0.05 *** 0.01) nogap nonotes"'
global rfstat `"stats(N r2, labels("Observations" "R-squared") fmt(%9.0fc %9.3f))"'

eststo clear
local a_list ""
local b_list ""
foreach y of local ylist {
    eststo a_`y': $olscmd ${P}`y' $Z $yfe $ctrl if $S==1, $olsopt
    local a_list `a_list' a_`y'
}
esttab `a_list' using "Table6_reducedform_${tag}.csv", replace $rfopt $rfstat ///
    mtitles("Unemployment rate" "High-skill" "Middle-skill" "Low-skill") ///
    mgroups("Unemp. / LF" "Occupational composition (share of employed)", pattern(1 1 0 0)) ///
    refcat($Z "Reduced form: 2001-2021 change", nolabel)
**********************************************************************
* Figure: First-stage relationship (state FE and controls partialled out)
**********************************************************************
egen pop01 = max(cond(year==2001, totpop, .)), by(LGAFINAL21)

* 그림에 표시할 first-stage 계수 (메인과 동일한 full-model)
xi: reg $X $Z i.state $ctrl if $S==1, vce(cluster LGAFINAL21)
scalar fs_b_num = _b[$Z]
local fs_b  = string(_b[$Z],  "%9.3f")
local fs_se = string(_se[$Z], "%9.3f")
test $Z
local fs_F  = string(r(F), "%9.1f")

preserve
keep if $S==1
egen state_id = group(state)

* 잔차 만들기 (state FE + 통제변수를 뺌)
quietly areg $X $ctrl, absorb(state_id)
predict rx, residuals
quietly areg $Z $ctrl, absorb(state_id)
predict rz, residuals
quietly summarize $X
replace rx = rx + r(mean)               // 보기 좋게 평균 복원
quietly summarize $Z
replace rz = rz + r(mean)

* 그림의 기울기 = 메인 first-stage 계수 검산
regress rx rz
assert reldif(_b[rz], fs_b_num) < 1e-6

* 텍스트 위치 (왼쪽 위)
quietly summarize rz
local xpos = r(min) + 0.03*(r(max)-r(min))
quietly summarize rx
local ypos = r(max) - 0.03*(r(max)-r(min))

twoway (scatter rx rz [aw=pop01], msymbol(Oh) mcolor(navy) mlwidth(medthin)) ///
       (lfit rx rz, lcolor(maroon) lwidth(medthick)), ///
       xtitle("{&Delta}ImmiShare{superscript:IV}", size(medlarge)) ///
       ytitle("{&Delta}ImmiShare", size(medlarge)) ///
       xlabel(, labsize(medlarge) nogrid) ylabel(, labsize(medlarge) nogrid) ///
       legend(off) graphregion(color(white)) plotregion(color(white))
graph export "$output/Figure/fig_firststage_${tag}.pdf", replace
graph export "$output/Figure/fig_firststage_${tag}.png", replace
restore

/*

twoway (scatter rx rz [aw=pop01], msymbol(Oh) mcolor(navy) mlwidth(medthin)) ///
       (lfit rx rz, lcolor(maroon) lwidth(medthick)), ///
       text(`ypos' `xpos' "Slope = `fs_b' (`fs_se')", place(se) size(medlarge)) ///
       xtitle("{&Delta}ImmiShare{superscript:IV}", size(medlarge)) ///
       ytitle("{&Delta}ImmiShare", size(medlarge)) ///
       xlabel(, labsize(medlarge) nogrid) ylabel(, labsize(medlarge) nogrid) ///
       legend(off) graphregion(color(white)) plotregion(color(white))
graph export "$output/Figure/fig_firststage_${tag}.pdf", replace
graph export "$output/Figure/fig_firststage_${tag}.png", replace
restore


"Notes: Each circle is an LGA; circle size is proportional to its 2001 population. Both variables are long differences between 2001 and 2021, residualized on state fixed effects and the 2001 controls. The line is the OLS fit (slope 0.766, s.e. 0.170); the Kleibergen-Paap F-statistic is 20.3."
*/

log close 
