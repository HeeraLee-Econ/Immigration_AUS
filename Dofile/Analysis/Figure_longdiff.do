***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia
* File   : Figure_longdiff.do
* Purpose: First-stage figure for the long-difference specification;
*          plots instrument vs immigration share (state FE and controls
*          partialled out via FWL), weighted by 2001 LGA population
* Input  : Data final/ABS_XY_final.dta
* Output : Output/Figure/fig_firststage_longdiff.pdf/.png
*          Output/Log/Test_longdiff.smcl
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main "/Users/ihuila/Research/AUS_immigration"
global raw    "${main}/Data raw"
global data   "${main}/Data cleaned"
global interim "${main}/Data interim"
global final  "${main}/Data final"
global table  "${main}/Output/Table"
global figure "${main}/Output/Figure"
global log    "${main}/Output/Log"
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
log using "$log/Test_${tag}.smcl", replace

global estopt  `"keep($X) coeflabels($X "Immigration share") b(%9.3f) se(%9.3f) star(* 0.10 ** 0.05 *** 0.01) nogap nonotes"'
global ivstat  `"stats(cdf widstat arf arfp N, labels("C-D F-stat" "K-P F-stat" "A-R F-stat" "A-R p-value" "Observations") fmt(%9.3f %9.3f %9.3f %9.3f %9.0fc))"'
global olsstat `"stats(N, labels("Observations") fmt(%9.0fc))"'

local ylist unemp_ratet highsk_share1t midsk_share1t lowsk_share1t
**********************************************************************
* Figure: First-stage relationship (state FE and controls partialled out)
**********************************************************************
egen pop01 = max(cond(year==2001, totpop, .)), by(LGAFINAL21)

* First-stage coefficient for figure annotation (full model, same as main spec)
xi: reg $X $Z i.state $ctrl if $S==1, vce(cluster LGAFINAL21)
scalar fs_b_num = _b[$Z]
local fs_b  = string(_b[$Z],  "%9.3f")
local fs_se = string(_se[$Z], "%9.3f")
test $Z
local fs_F  = string(r(F), "%9.1f")

preserve
keep if $S==1
egen state_id = group(state)

quietly areg $X $ctrl, absorb(state_id)
predict rx, residuals
quietly areg $Z $ctrl, absorb(state_id)
predict rz, residuals
quietly summarize $X
replace rx = rx + r(mean)              
quietly summarize $Z
replace rz = rz + r(mean)

regress rx rz
assert reldif(_b[rz], fs_b_num) < 1e-6

* Text annotation position (upper left)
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
graph export "$figure/fig_firststage_${tag}.pdf", replace
graph export "$figure/fig_firststage_${tag}.png", replace
restore

log close 
