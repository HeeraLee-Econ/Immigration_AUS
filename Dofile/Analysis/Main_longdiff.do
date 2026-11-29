***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia
* File   : Main_longdiff.do
* Purpose: Main IV regression results using long difference (2001–2021);
*          produces Tables 1–5 (summary stats, OLS, 2SLS, by gender,
*          leave-one-country-out, pre-trend robustness)
* Input  : Data final/ABS_XY_final.dta
* Output : Output/Table/Table1_longdiff.csv through Table5_pretrend_longdiff.csv
*          Output/Log/Main_longdiff.smcl
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main "/Users/ihuila/Research/AUS_immigration"
global raw     "${main}/Data raw"
global data    "${main}/Data cleaned"
global interim "${main}/Data interim"
global final   "${main}/Data final"
global table   "${main}/Output/Table"
global figure  "${main}/Output/Figure"
global log     "${main}/Output/Log"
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

capture log close
log using "$log/Main_${tag}.smcl", replace

* First-stage coefficient (for footnote)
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
esttab using "$table/Table1_${tag}.csv", replace ///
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
esttab `olist' using "$table/Table2_${tag}.csv", replace $estopt ///
    mtitles("Unemployment rate" "High-skill" "Middle-skill" "Low-skill") ///
    mgroups("Unemp. / LF" "Occupational composition (share of employed)", pattern(1 1 0 0)) ///
    $olsstat refcat($X "$olslab", nolabel)
esttab `ilist' using "$table/Table2_${tag}.csv", append $estopt nomtitles nonumbers ///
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
esttab `glistm' using "$table/Table3_${tag}.csv", replace $estopt ///
    mtitles("Unemployment rate" "High-skill" "Middle-skill" "Low-skill") ///
    mgroups("Unemp. / LF" "Occupational composition (share of employed)", pattern(1 1 0 0)) ///
    $ivstat refcat($X "Panel A. Male", nolabel)
esttab `glistf' using "$table/Table3_${tag}.csv", append $estopt nomtitles nonumbers ///
    $ivstat refcat($X "Panel B. Female", nolabel) ///
    addnotes($fsnote $vnote)

**********************************************************************
* Table 4: Leave-one-country-out IV
**********************************************************************
local cnames  India China Malaysia Philippines SriLanka 
local letters A B C D E 

eststo clear
local k = 0
foreach c of local cnames {
    local ++k
    local L : word `k' of `letters'
    local clist ""
    foreach y of local ylist {
        eststo r`k'_`y': $ivcmd ${P}`y' ($X = ${Z}_excl`c') $yfe $ctrl if $S==1, $ivopt
        local clist `clist' r`k'_`y'
    }
    if `k'==1 {
        esttab `clist' using "$table/Table4_leaveout_${tag}.csv", replace $estopt ///
            mtitles("Unemployment rate" "High-skill" "Middle-skill" "Low-skill") ///
            mgroups("Unemp. / LF" "Occupational composition (share of employed)", pattern(1 1 0 0)) ///
            $ivstat refcat($X "Panel `L'. Excluding `c'", nolabel)
    }
    else if `k'<8 {
        esttab `clist' using "$table/Table4_leaveout_${tag}.csv", append $estopt nomtitles nonumbers ///
            $ivstat refcat($X "Panel `L'. Excluding `c'", nolabel)
    }
    else {
        esttab `clist' using "$table/Table4_leaveout_${tag}.csv", append $estopt nomtitles nonumbers ///
            $ivstat refcat($X "Panel `L'. Excluding `c'", nolabel) ///
            addnotes($vnote "Each panel drops the listed origin country from the shift-share instrument; the endogenous variable is unchanged." "The baseline estimates with all origin countries are in Table 2, Panel B.")
    }
}
**********************************************************************
* Table 5: Controlling for the 1996-2001 change in the outcome **********************************************************************
eststo clear
local plist ""
foreach y of local ylist {
    eststo p_`y': $ivcmd ${P}`y' ($X = $Z) $yfe $ctrl pre_`y' if $S==1, $ivopt
    local plist `plist' p_`y'
}
esttab `plist' using "$table/Table5_pretrend_${tag}.csv", replace $estopt ///
    mtitles("Unemployment rate" "High-skill" "Middle-skill" "Low-skill") ///
    mgroups("Unemp. / LF" "Occupational composition (share of employed)", pattern(1 1 0 0)) ///
    $ivstat ///
    addnotes($vnote "Controls additionally include the 1996-2001 change in the same outcome. The baseline estimates are in Table 2, Panel B.")
	
log close

