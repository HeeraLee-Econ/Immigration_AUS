***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment?
* File   : ABS_figure_longdiff.do
* Purpose: IV diagnostics, figures, and robustness tables (long-difference)
*   1. Reduced form (Table 6)
*   2. First-stage scatter figure
*   3. Cumulative leave-top-j-out estimates (Table 7)
*   4. Pre-trend / dynamic reduced form by 5-year window (Table 9, figure)
*   5. Balance: 1991 origin shares on LGA characteristics (Table 8)
*   6. Alternative estimators (Table 10)
* Input  : Data final/ABS_XY_final.dta, processingIV.dta,
*          Rotemberg_ld_highsk_results.dta
* Output : Output/figures, Output/tables
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all
set more off

* ===== Set project root path =====
* Update this to your project directory before running
global main "/ENTER_YOUR_PROJECT_PATH"
global raw "${main}/Data raw"
global data "${main}/Data cleaned"
global interim "${main}/Data interim"
global final "${main}/Data final"
global output "${main}/Output"

global tag    "longdiff"
global P      "ld_"
global X      "ldXit"
global Z      "ldZit"
global S      "sample1"
global ld_demo oldshare_01 bachshare_01
global ctrl   "$ld_demo"
global yfe    "i.state"
global olscmd "xi: reg"
global olsopt "vce(cluster LGAFINAL21)"

cd "$output/Table2"
capture log close
log using "$output/Log/Figure_${tag}.smcl", replace

use "$final/ABS_XY_final.dta", clear
sort LGAFINAL21 year 
order LGAFINAL21 year 
gen sample1 = 1 if year==2021

local ylist unemp_ratet highsk_share1t midsk_share1t lowsk_share1t
**********************************************************************
* 1. Table 6: Reduced form: 2001-2021 change on the instrument
**********************************************************************
global rfopt `"keep($Z) coeflabels($Z "Instrument") b(%9.3f) se(%9.3f) star(* 0.10 ** 0.05 *** 0.01) nogap nonotes"'
global rfstat `"stats(N r2, labels("Observations" "R-squared") fmt(%9.0fc %9.3f))"'

eststo clear
local a_list ""
foreach y of local ylist {
    eststo a_`y': $olscmd ${P}`y' $Z $yfe $ctrl if $S==1, $olsopt
    local a_list `a_list' a_`y'
}
esttab `a_list' using "Table6_reducedform_${tag}.csv", replace $rfopt $rfstat ///
    mtitles("Unemployment rate" "High-skill" "Middle-skill" "Low-skill") ///
    mgroups("Unemp. / LF" "Occupational composition (share of employed)", pattern(1 1 0 0)) ///
    refcat($Z "Reduced form: 2001-2021 change", nolabel)

**********************************************************************
* 2. Figure: First-stage relationship (state FE and controls partialled out)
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

twoway (scatter rx rz [aw=pop01], msymbol(Oh) mcolor(navy) mlwidth(medthin)) ///
       (lfit rx rz, lcolor(maroon) lwidth(medthick)), ///
       xtitle("{&Delta}Immigrant share{superscript:IV}", size(medlarge)) ///
       ytitle("{&Delta}Immigrant share", size(medlarge)) ///
       xlabel(, labsize(medlarge) nogrid) ylabel(, labsize(medlarge) nogrid) ///
       legend(off) graphregion(color(white)) plotregion(color(white))
graph export "$output/Figure/fig_firststage_${tag}.pdf", replace
graph export "$output/Figure/fig_firststage_${tag}.png", replace
restore

* 그림 노트: "Each circle is an LGA; circle size is proportional to its 2001 population. Both variables are long
*   differences between 2001 and 2021, residualized on state fixed effects and the 2001 controls. The line is the
*   OLS fit (slope `fs_b', s.e. `fs_se'); the Kleibergen-Paap F-statistic is `fs_F'."
* 기울기를 그림 안에 넣으려면 twoway 옵션에 추가: text(`ypos' `xpos' "Slope = `fs_b' (`fs_se')", place(se))

**********************************************************************
* 3. Table 7: Cumulative leave-top-j-out estimates
*    (make_IV.do 에서 ldZit_exclTop1~5 를 만든 뒤에만 실행)
**********************************************************************
confirm variable ldZit_exclTop1          // 없으면 여기서 멈춤 (make_IV.do, merge_XY_ABS.do 재실행 필요)

local names `" "India" "China" "Malaysia" "Sri Lanka" "Philippines" "'
tempfile res
postfile P str20 outcome int j str80 excluded double(b se F) using `res'

foreach y in highsk_share1t midsk_share1t {
    quietly xi: ivreg2 ${P}`y' ($X = $Z) $yfe $ctrl if $S==1, cluster(LGAFINAL21) robust
    post P ("`y'") (0) ("None") (_b[$X]) (_se[$X]) (e(widstat))
    local cum ""
    forvalues j = 1/5 {
        local c : word `j' of `names'
        local cum = cond(`j'==1, "`c'", "`cum', `c'")
        quietly xi: ivreg2 ${P}`y' ($X = ${Z}_exclTop`j') $yfe $ctrl if $S==1, cluster(LGAFINAL21) robust
        post P ("`y'") (`j') ("`cum'") (_b[$X]) (_se[$X]) (e(widstat))
    }
}
postclose P

use `res', clear
gen lb = b - 1.96*se
gen ub = b + 1.96*se
export delimited using "$output/Table2/Table7_cumulative_leaveout_${tag}.csv", replace
/*
**********************************************************************
* E0. 준비: 출신국별 z_k, share s_k, 1996 특성, 상위 5개국 목록
**********************************************************************
use "$final/ABS_XY_final.dta", clear
gen sample1 = 1 if year==2021
egen state_id = group(state)
egen double Zld = max(ldZit), by(LGAFINAL21)     // 2021행에만 있는 ldZit를 모든 행으로 복사

preserve
use "$interim/ABS/X/processingIV.dta", clear
keep if year==2021 & countrycode!="AUS"
gen double z_ = ldZit_p / pop_i91                 // z_k = share91_k * ldg_k / pop_i91
gen double s_ = share91
keep LGAFINAL21 countrycode z_ s_ pop_i91
reshape wide z_ s_, i(LGAFINAL21 pop_i91) j(countrycode) string
tempfile comp
save `comp'
restore
merge m:1 LGAFINAL21 using `comp', nogen

foreach v in oldshare bachshare_ageall med_inc_hh {
    egen double `v'_96 = max(cond(year==1996, `v', .)), by(LGAFINAL21)
}
gen double lnpop91 = ln(pop_i91)
gen double lninc_96 = ln(med_inc_hh_96)

preserve
use "$interim/ABS/Rotemberg/Rotemberg_ld_highsk_results.dta", clear
drop if country=="ZZZ"
gsort -abs_alpha
keep in 1/5
levelsof country, local(top5) clean
restore
di as result "top 5: `top5'"

**********************************************************************
* E. Pre-trend / dynamic reduced form by 5-year window
*    window 2001 = 1996-2001 (placebo), 2006 = 2001-06, ..., 2021 = 2016-21
**********************************************************************
local zlist "Zld"
foreach c of local top5 {
    local zlist `zlist' z_`c'
}
tempfile pt
postfile P str20 outcome str12 instr int win double(b se) using `pt'
foreach y in highsk_share1t midsk_share1t {
    foreach z of local zlist {
        foreach w in 2001 2006 2011 2016 2021 {
            quietly xi: reg d_`y' `z' $yfe $ctrl if year==`w', vce(cluster LGAFINAL21)
            post P ("`y'") ("`z'") (`w') (_b[`z']) (_se[`z'])
        }
    }
}
postclose P

preserve
use `pt', clear
gen lb = b - 1.96*se
gen ub = b + 1.96*se
gen str12 lbl = cond(instr=="Zld", "All origins", substr(instr,3,.))
export delimited using "$output/Table2/Table9_pretrend_windows_${tag}.csv", replace

foreach y in highsk_share1t midsk_share1t {
    twoway (rcap lb ub win, lcolor(navy)) (scatter b win, msymbol(O) mcolor(navy)) ///
           if outcome=="`y'", ///
           by(lbl, yrescale rows(2) legend(off) note("") graphregion(color(white))) ///
           yline(0, lcolor(gs10)) xline(2003.5, lpattern(dash) lcolor(maroon)) ///
           xlabel(2001 "96-01" 2006 "01-06" 2011 "06-11" 2016 "11-16" 2021 "16-21", labsize(small) angle(45)) ///
           xtitle("") ytitle("Reduced-form coefficient") ylabel(, nogrid)
    graph export "$output/Figure/fig_pretrend_`y'_${tag}.pdf", replace
}
restore

**********************************************************************
* F. Balance: 1991 origin share on LGA characteristics (1996 values; pop 1991)
**********************************************************************
foreach v in lnpop91 oldshare_96 bachshare_ageall_96 lninc_96 {
    quietly summarize `v' if $S==1
    gen double std_`v' = (`v' - r(mean)) / r(sd)
}
local xs std_lnpop91 std_oldshare_96 std_bachshare_ageall_96 std_lninc_96 metro1

eststo clear
local l1 ""
local l2 ""
foreach c of local top5 {
    gen double s100_`c' = 100 * s_`c'
    eststo b1_`c': reg s100_`c' `xs' if $S==1, vce(robust)
    local l1 `l1' b1_`c'
    eststo b2_`c': xi: reg s100_`c' `xs' i.state if $S==1, vce(robust)
    local l2 `l2' b2_`c'
}
global balopt `"keep(`xs') coeflabels(std_lnpop91 "Log population (1991)" std_oldshare_96 "Elderly share (1996)" std_bachshare_ageall_96 "College share (1996)" std_lninc_96 "Log median hh income (1996)" metro1 "Metro") b(%9.3f) se(%9.3f) star(* 0.10 ** 0.05 *** 0.01) nogap nonotes stats(N r2, labels("Observations" "R-squared") fmt(%9.0fc %9.3f))"'
esttab `l1' using "Table8_balance_${tag}.csv", replace $balopt mtitles(`top5') refcat(std_lnpop91 "Panel A. No state fixed effects", nolabel)
esttab `l2' using "Table8_balance_${tag}.csv", append  $balopt nomtitles nonumbers refcat(std_lnpop91 "Panel B. With state fixed effects", nolabel)
*/

**********************************************************************
* G0. 섹션 G 준비: 출신국별 z_k (29개), state_id, sample1
**********************************************************************
use "$final/ABS_XY_final.dta", clear
gen sample1 = 1 if year==2021
egen state_id = group(state)

preserve
use "$interim/ABS/X/processingIV.dta", clear
keep if year==2021 & countrycode!="AUS"
gen double z_ = ldZit_p / pop_i91              // z_k = share91_k * ldg_k / pop_i91
keep LGAFINAL21 countrycode z_
reshape wide z_, i(LGAFINAL21) j(countrycode) string
tempfile comp
save `comp'
restore
merge m:1 LGAFINAL21 using `comp', nogen

**********************************************************************
* G. Alternative estimators (29 instruments): 2SLS, LIML, MBTSLS vs Bartik 2SLS
*    btsls.ado 가 /Users/ihuila/ado 에 있어야 함
**********************************************************************
adopath ++ "/Users/ihuila/ado"
which btsls

local zall ""
foreach v of varlist z_* {
    local zall `zall' `v'
}

tempfile tb
postfile T str20 outcome str24 est double(b se J Jp) using `tb'
preserve
keep if $S==1
foreach y in unemp_ratet highsk_share1t midsk_share1t lowsk_share1t {
    quietly xi: reg ${P}`y' $X $yfe $ctrl, vce(cluster LGAFINAL21)
    post T ("`y'") ("OLS") (_b[$X]) (_se[$X]) (.) (.)

    quietly xi: ivreg2 ${P}`y' ($X = $Z) $yfe $ctrl, cluster(LGAFINAL21) robust
    post T ("`y'") ("Bartik 2SLS") (_b[$X]) (_se[$X]) (.) (.)

    quietly xi: ivreg2 ${P}`y' ($X = `zall') $yfe $ctrl, cluster(LGAFINAL21) robust
    post T ("`y'") ("2SLS (29 instr.)") (_b[$X]) (_se[$X]) (e(j)) (e(jp))

    quietly xi: ivreg2 ${P}`y' ($X = `zall') $yfe $ctrl, liml cluster(LGAFINAL21) robust
    post T ("`y'") ("LIML (29 instr.)") (_b[$X]) (_se[$X]) (e(j)) (e(jp))

    quietly btsls, z(`zall') y(${P}`y') x($X) ktype(mbtsls) controls($ctrl) absorb(state_id)
    post T ("`y'") ("MBTSLS (29 instr.)") (r(beta)) (.) (.) (.)
}
restore
postclose T

use `tb', clear
export delimited using "$output/Table2/Table10_alt_estimators_${tag}.csv", replace

/*
**********************************************************************
* H. Rotemberg weight (y) vs beta_k (x): 각 점 = 출신국 (Wright Fig. 5-6 형태)
*    수직 점선 = 전체 추정치 Sum alpha_k * beta_k
**********************************************************************
local ah = ustrunescape("\u03b1\u0302")        // α̂
local bh = ustrunescape("\u03b2\u0302")        // β̂

* 국가코드 -> 국가이름 사전 (COB 파일에 이미 있음)
preserve
use "$interim/ABS/X/COB2021_robust_from2021_v501.dta", clear
keep countrycode cob
duplicates drop
rename (countrycode cob) (country cname)
replace cname = "South Korea"   if country=="KOR"
replace cname = "United States" if country=="USA"
replace cname = "Rest of world" if country=="ZZZ"      // "Born elsewhere" 묶음
tempfile names
save `names'
restore

foreach t in ld_highsk ld_midsk {
    use "$interim/ABS/Rotemberg/Rotemberg_`t'_results.dta", clear
    merge 1:1 country using `names', keep(master match) nogen

    gen double ab = alpha_hat * Beta
    quietly summarize ab
    local bov = r(sum)

    gsort -abs_alpha
    gen rank = _n
    gen str30 lab = cname if rank <= 5            // weight가 큰 상위 5개국만 이름 표시

    twoway (scatter alpha_hat Beta, msymbol(O) mcolor(navy%60) msize(medium) ///
                mlabel(lab) mlabcolor(navy) mlabsize(medium) mlabposition(1)), ///
           xline(`bov', lpattern(dash) lcolor(black)) yline(0, lcolor(gs12)) ///
           xtitle("Effect (`bh'{subscript:k})", size(medlarge)) ///
           ytitle("Weight (`ah'{subscript:k})", size(medlarge)) ///
           xlabel(, labsize(medlarge) nogrid) ylabel(, labsize(medlarge) nogrid) ///
           legend(off) graphregion(color(white)) plotregion(color(white))
    graph export "$output/Figure/fig_alpha_beta_`t'.pdf", replace
}
*/
log close
**********************************************************************
* END
**********************************************************************
