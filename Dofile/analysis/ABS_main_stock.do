***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment?
* File   : ABS_main_stock.do
* Purpose: Robustness check using immigrant stock share (levels) as
*          treatment variable in place of the first-difference specification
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

gen sample1 = year>=2001&year<=2021 

global demo      oldshare_lag bachshare_ageall_lag         
global d_demo    oldshare_lag bachshare_ageall_lag         
global ld_demo   oldshare_01  bachshare_01                
xtset LGAFINAL21 year
global tag    "stock"
global P      ""
global X      "Xit"
global Z      "Zit"
global S      "sample1"
global ctrl   "$demo"
global yfe    "i.year"
global ivcmd  "xi: xtivreg2"
global ivopt  "cluster(LGAFINAL21) robust first fe"
global olscmd "xi: reg"
global olsopt "vce(cluster LGAFINAL21)"
global olslab "Panel A. Pooled OLS (no LGA fixed effects)"
global ivlab  "Panel B. FE-IV"
global fscmd  "xtreg"
global fsopt  "fe vce(cluster LGAFINAL21)"
global vnote  `""LGA fixed effects: Yes. Year fixed effects: Yes." "Controls: elderly population share and college graduate share, lagged one census period (t-5)." "Robust standard errors clustered at the LGA level in parentheses." "*** p<0.01, ** p<0.05, * p<0.1""'

cd "$output/Table2"
capture log close
log using "$output/Log/Main_${tag}.smcl", replace

* first-stage 계수 (각주용)
${fscmd} $X $Z $yfe $ctrl if $S==1, $fsopt
local fs_b  = string(_b[$Z], "%9.3f")
local fs_se = string(_se[$Z], "%9.3f")
global fsnote `""IV estimates. First-stage coefficient on the instrument: `fs_b' (`fs_se').""'
di "First stage: `fs_b' (`fs_se')"

global estopt  `"keep($X) coeflabels($X "Immigration share") b(%9.3f) se(%9.3f) star(* 0.10 ** 0.05 *** 0.01) nogap nonotes"'
global ivstat  `"stats(cdf widstat arf arfp N, labels("C-D F-stat" "K-P F-stat" "A-R F-stat" "A-R p-value" "Observations") fmt(%9.3f %9.3f %9.3f %9.3f %9.0fc))"'
global olsstat `"stats(N, labels("Observations") fmt(%9.0fc))"'

local ylist unemp_ratet highsk_share1t midsk_share1t lowsk_share1t
**********************************************************************
* Table 1: Summary statistics
**********************************************************************
estpost summarize ${P}unemp_ratet ${P}highsk_share1t ${P}midsk_share1t ${P}lowsk_share1t $X $Z $ctrl if $S==1
local c1 : word 1 of $ctrl
esttab using "Table1_${tag}.csv", replace ///
    cells("mean(fmt(3)) sd(fmt(3)) min(fmt(3)) max(fmt(3)) count(fmt(0))") ///
    nomtitle nonumber noobs ///
    coeflabels(${P}unemp_ratet "Unemployment rate" ${P}highsk_share1t "High-skill" ///
        ${P}midsk_share1t "Middle-skill" ${P}lowsk_share1t "Low-skill" ///
        $X "Immigration share" $Z "Instrument" ///
        oldshare_lag "Elderly share (start of period)" bachshare_ageall_lag "College graduate share (start of period)" ///
        oldshare_01 "Elderly share (2001)" bachshare_01 "College graduate share (2001)") ///
    refcat(${P}unemp_ratet "Panel A. Outcomes" $X "Panel B. Immigration exposure" `c1' "Panel C. Controls", nolabel)
**********************************************************************
* Table 2: Main results (overall) - Panel A: OLS / Panel B: IV
**********************************************************************
eststo clear
local olist ""
local ilist ""
foreach y of local ylist {
    eststo o_`y': $olscmd ${P}`y' $X $yfe $ctrl if $S==1, $olsopt
    local olist `olist' o_`y'
}
foreach y of local ylist {
    eststo i_`y': $ivcmd ${P}`y' ($X = $Z) $yfe $ctrl if $S==1, $ivopt
    local ilist `ilist' i_`y'
}
esttab `olist' using "Table2_${tag}.csv", replace $estopt ///
    mtitles("Unemployment rate" "High-skill" "Middle-skill" "Low-skill") ///
    mgroups("Unemp. / LF" "Occupational composition (share of employed)", pattern(1 1 0 0)) ///
    $olsstat refcat($X "$olslab", nolabel)
esttab `ilist' using "Table2_${tag}.csv", append $estopt nomtitles nonumbers ///
    $ivstat refcat($X "$ivlab", nolabel) ///
    addnotes($fsnote $vnote)
**********************************************************************
* Table 3: By gender (IV) - Panel A: Male / Panel B: Female
**********************************************************************
eststo clear
foreach g in m f {
    local glist`g' ""
    foreach y in unemp_rate highsk_share1 midsk_share1 lowsk_share1 {
        eststo g`g'_`y': $ivcmd ${P}`y'`g' ($X = $Z) $yfe $ctrl if $S==1, $ivopt
        local glist`g' `glist`g'' g`g'_`y'
    }
}
esttab `glistm' using "Table3_${tag}.csv", replace $estopt ///
    mtitles("Unemployment rate" "High-skill" "Middle-skill" "Low-skill") ///
    mgroups("Unemp. / LF" "Occupational composition (share of employed)", pattern(1 1 0 0)) ///
    $ivstat refcat($X "Panel A. Male", nolabel)
esttab `glistf' using "Table3_${tag}.csv", append $estopt nomtitles nonumbers ///
    $ivstat refcat($X "Panel B. Female", nolabel) ///
    addnotes($fsnote $vnote)
log close
