***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment?
* File   : ABS_main_stacked.do
* Purpose: Main IV regression results using stacked 10-year differences
*          (2001-2011 and 2011-2021); produces Table 4 (OLS and 2SLS)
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
xi: reg ~  per2 i.state $control , vce(cluster LGAFINAL21) 

period fixed effect, 
state fixed effects, 
control (start of period), 
clustered SE 
----------------------------------
2SLS 
xi: ivreg2 (X=Z) per2 i.state $control, cluster(LGAFINAL21) robust first 

period fixed effect, 
state fixed effects, 
control (start of period), 
clustered SE, 
*/

gen sample1 = inlist(year,2011,2021)
gen byte per2 = (year==2021) if sample1==1      // period fixed effect (2011-2021 = 1, 2001-2011 = 0)

global ld2_demo  oldshare_t0  bachshare_ageall_t0

xtset LGAFINAL21 year
global tag    "stacked"
global P      "ld2_"
global X      "ld2Xit"
global Z      "ld2Zit"
global S      "sample1"
global ctrl   "$ld2_demo"
global yfe    "per2 i.state"
global ivcmd  "xi: ivreg2"
global ivopt  "cluster(LGAFINAL21) robust first"
global olscmd "xi: reg"
global olsopt "vce(cluster LGAFINAL21)"
global olslab "Panel A. OLS (stacked long difference, 10-year)"
global ivlab  "Panel B. 2SLS (stacked long difference, 10-year)"
global fscmd  "xi: reg"
global fsopt  "vce(cluster LGAFINAL21)"
global vnote  `""Stacked long difference: 2001-2011 and 2011-2021 (10-year changes), 992 LGA-period observations (496 LGAs x 2 periods)." "All columns include state fixed effects and a period fixed effect." "Controls: elderly population share and college graduate share at the start of each period (2001 for 2001-2011, 2011 for 2011-2021)." "Standard errors clustered at the LGA level (each LGA appears in both periods)." "*** p<0.01, ** p<0.05, * p<0.1""'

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
        oldshare_t0 "Elderly share (start of period)" bachshare_ageall_t0 "College graduate share (start of period)") ///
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
        esttab `clist' using "Table4_leaveout_${tag}.csv", replace $estopt ///
            mtitles("Unemployment rate" "High-skill" "Middle-skill" "Low-skill") ///
            mgroups("Unemp. / LF" "Occupational composition (share of employed)", pattern(1 1 0 0)) ///
            $ivstat refcat($X "Panel `L'. Excluding `c'", nolabel)
    }
    else if `k'<8 {
        esttab `clist' using "Table4_leaveout_${tag}.csv", append $estopt nomtitles nonumbers ///
            $ivstat refcat($X "Panel `L'. Excluding `c'", nolabel)
    }
    else {
        esttab `clist' using "Table4_leaveout_${tag}.csv", append $estopt nomtitles nonumbers ///
            $ivstat refcat($X "Panel `L'. Excluding `c'", nolabel) ///
            addnotes($vnote "Each panel drops the listed origin country from the shift-share instrument; the endogenous variable is unchanged." "The baseline estimates with all origin countries are in Table 2, Panel B.")
    }
}

**********************************************************************
* Table 5: Controlling for the 1996-2001 change in the outcome
**********************************************************************
eststo clear
local plist ""
foreach y of local ylist {
    eststo p_`y': $ivcmd ${P}`y' ($X = $Z) $yfe $ctrl pre_`y' if $S==1, $ivopt
    local plist `plist' p_`y'
}
esttab `plist' using "Table5_pretrend_${tag}.csv", replace $estopt ///
    mtitles("Unemployment rate" "High-skill" "Middle-skill" "Low-skill") ///
    mgroups("Unemp. / LF" "Occupational composition (share of employed)", pattern(1 1 0 0)) ///
    $ivstat ///
    addnotes($vnote "Controls additionally include the 1996-2001 change in the same outcome (an LGA-level variable, same value in both periods). The baseline estimates are in Table 2, Panel B.")
	
log close
