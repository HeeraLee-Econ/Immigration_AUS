***********************************************************************
* Which Origins Drive Estimates of Immigration's Employment Effects? Evidence from Australia
* File   : rotem_longdiff_highsk.do
* Purpose: Rotemberg weight decomposition (Goldsmith-Pinkham, Sorkin &
*          Swift 2020) of the shift-share immigration IV for the
*          high-skill employment share outcome; long-difference version
*          (N = 496 LGAs, 2001–2021)
*          Controls match main spec: oldshare_01, bachshare_01, state FE
* Input  : Data cleaned/ABS_immi_rotem.dta
*          Data final/ABS_XY_final.dta
* Output : Data interim/Rotemberg/Rotemberg_ld_highsk_results.dta
*          Output/Table/RotembergAll/A/B/D/E_ld_highsk.csv
*          Output/Figure/fig_rotemberg_bubble_ld_highsk_F.pdf/.png
*          Output/Log/Rotemberg_ld_highsk.smcl
* Note   : Requires bartik_weight.ado and ch_weak.ado (install separately)
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all
set more off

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

	which ch_weak
	which bartik_weight
**********************************************************************
local y   ld_highsk_share1t    // outcome variable
local tag ld_highsk            // output file suffix

global ld_demo oldshare_01 bachshare_01
local KLIST CAN CHN DEU EGY FJI GBR GRC HKG IDN IND IRL IRN IRQ ITA JPN KOR LBN LKA MYS NLD NZL PHL POL SGP THA USA VNM ZAF ZZZ

capture log close
log using "$log/Rotemberg_`tag'.smcl", replace

**********************************************************************
* 1. Data: load share91<k>, g_kt<k> (for 1991 N_k), ldg_kt<k>,
*          plus Y, ldXit, ldZit, and controls
**********************************************************************
use "$data/ABS_immi_rotem.dta", clear
keep LGAFINAL21 year pop_i91 share91* g_kt* ldg_kt*
drop share91AUS
merge 1:1 LGAFINAL21 year using "$final/ABS_XY_final.dta", assert(3) nogen

* National immigrant counts by origin in 1991 (N_k,1991) for Panel D origin-share
foreach k of local KLIST {
    quietly summarize g_kt`k' if year==1991
    assert r(N) > 0 & r(sd) < 1e-6
    scalar N91_`k' = r(mean)
}

* Keep 2021 cross-section only; align sample with main table (drop any missing)
keep if year==2021
egen state_id = group(state)
gen byte smp = !missing(`y', ldXit, ldZit, oldshare_01, bachshare_01, state_id)
keep if smp
count
di as result "LD Rotemberg sample N = " r(N)

**********************************************************************
* 2. Country-level instrument slices: z_k = share91_k * ldg_kt_k / pop_i91
*    Verify: sum of z_k across k equals ldZit
**********************************************************************
foreach k of local KLIST {
    gen double z_`k' = share91`k' * ldg_kt`k' / pop_i91
}

local zlist ""
local glist ""
foreach k of local KLIST {
    gen double zs_`k' = share91`k' / pop_i91   // instrument share component
    gen double gs_`k' = ldg_kt`k'              // shift component (long-diff)
    local zlist `zlist' zs_`k'
    local glist `glist' gs_`k'
}

egen double Zrebuilt = rowtotal(z_*)

* Verification 1: reconstructed Z equals ldZit from main analysis
gen double dz = Zrebuilt - ldZit
summarize dz
assert abs(dz) < 1e-5
drop dz
**********************************************************************
* 3. FWL residualization: partial out state FE and $ld_demo controls
*    Residualized variables carry suffix _r
**********************************************************************
xi i.state
capture program drop fwl
program define fwl
    syntax varlist
    foreach v of local varlist {
        quietly areg `v' $ld_demo, absorb(state_id)
        quietly predict double `v'_r, residuals
    }
end

fwl `y' ldXit Zrebuilt
foreach k of local KLIST {
    fwl z_`k'
}

**********************************************************************
* 4. Overall Bartik coefficient (residualized IV regression)
*    Verification 2: matches main spec 2SLS coefficient
**********************************************************************
ivreg2 `y'_r (ldXit_r = Zrebuilt_r), cluster(LGAFINAL21) robust
scalar b_overall = _b[ldXit_r]

gen double zx = Zrebuilt_r * ldXit_r
quietly summarize zx
scalar denom = r(sum)   // denominator of Rotemberg alpha: Z'x
drop zx

ivreg2 `y' (ldXit = ldZit) _Istate_* $ld_demo, cluster(LGAFINAL21) robust   // main spec
di as result "main ivreg2 = " %10.6f _b[ldXit] "   vs  b_overall = " %10.6f b_overall
assert reldif(_b[ldXit], b_overall) < 1e-4

**********************************************************************
* 4b. GPSS bartik_weight.ado: compute alpha_k, beta_k, G_k
**********************************************************************
bartik_weight, z(`zlist') weightstub(`glist') x(ldXit) y(`y') ///
               controls($ld_demo) absorb(state_id)
matrix A  = r(alpha)
matrix B  = r(beta)
matrix GG = r(G)

**********************************************************************
* 5. Country loop: alpha_k, beta_k, SE, F, G_k, Var(z_k)
**********************************************************************
tempfile res
postfile P str5 country double(alpha_hat Beta se_Beta F KPF CDF Gk Var_zk N91) using `res'

local i = 0
foreach k of local KLIST {
    local ++i

    * Results from GPSS bartik_weight
    scalar s_alpha = A[`i',1]
    scalar s_b     = B[`i',1]
    scalar s_g     = GG[`i',1]

    * Verification: FWL-derived alpha_k matches GPSS ado
    gen double zx = z_`k'_r * ldXit_r
    quietly summarize zx
    assert reldif(s_alpha, r(sum)/denom) < 1e-5
    drop zx

    * Main-spec full-model IV for beta_k verification; also store SE, KPF, CDF
    quietly ivreg2 `y' (ldXit = z_`k') _Istate_* $ld_demo, cluster(LGAFINAL21) robust
    assert reldif(s_b, _b[ldXit]) < 1e-5
    scalar s_se  = _se[ldXit]
    scalar s_kpf = e(widstat)
    scalar s_cdf = e(cdf)

    * F_k: first-stage F from OLS with clustered SE (replicates GPSS code)
    quietly regress ldXit z_`k' _Istate_* $ld_demo, vce(cluster LGAFINAL21)
    quietly test z_`k'
    scalar s_F = r(F)

    * Var(z_k): cross-LGA variance of 1991 settlement share
    quietly summarize share91`k'
    scalar s_vz = r(Var)

    post P ("`k'") (s_alpha) (s_b) (s_se) (s_F) (s_kpf) (s_cdf) (s_g) (s_vz) (N91_`k')
}
postclose P

**********************************************************************
* 5b. Weak-IV robust 95% CI (ch_weak, grid -10 to 10), all countries
**********************************************************************
local arfile "$interim/Rotemberg/AR_`tag'.dta"
postfile Q str5 country double(ar_lb ar_ub) using "`arfile'", replace
foreach k of local KLIST {
    ch_weak, p(.05) beta_range(-10(.1)10) y(`y') x(ldXit) z(z_`k') ///
             controls($ld_demo _Istate_*) cluster(LGAFINAL21)
    post Q ("`k'") (r(beta_min)) (r(beta_max))
}
postclose Q

**********************************************************************
* 6. Compile results
*    Verification 3: sum of alpha_k = 1
*    Verification 4: sum of alpha_k * beta_k = b_overall
**********************************************************************
use `res', clear
merge 1:1 country using "`arfile'", nogen
gen double abs_alpha = abs(alpha_hat)

quietly summarize alpha_hat
di as result "Sum of Rotemberg weights = " %10.6f r(sum)
assert abs(r(sum) - 1) < 1e-6

gen double ab = alpha_hat * Beta
quietly summarize ab
di as result "Overall IV coef = " %10.6f b_overall "   Rotemberg recomposed = " %10.6f r(sum)
assert abs(r(sum) - b_overall) < 1e-6
drop ab

egen double total_N91 = total(N91)
gen double origin_share = 100 * N91 / total_N91
drop total_N91

order country alpha_hat abs_alpha Beta se_Beta F KPF CDF Gk Var_zk N91 origin_share ar_lb ar_ub
save "$interim/Rotemberg/Rotemberg_`tag'_results.dta", replace
export delimited using "$table/RotembergAll_`tag'.csv", replace

**********************************************************************
* 7-1. Bubble plot (GPSS-style): beta_k vs first-stage F, size = |alpha_k|
*      Plot only countries with F >= 5; ZZZ excluded from plot only
**********************************************************************
gen double Beta_pos = Beta if alpha_hat >= 0
gen double Beta_neg = Beta if alpha_hat <  0
/*
replace Beta_pos = . if country=="ZZZ"
replace Beta_neg = . if country=="ZZZ"
*/

set scheme s2color
twoway (scatter Beta_pos Beta_neg F if F>=5 [aweight=abs_alpha], ///
            msymbol(Oh Dh) mcolor(navy maroon)), ///
    yline(`=b_overall', lpattern(dash) lcolor(black)) ///
    legend(label(1 "Positive Weights") label(2 "Negative Weights") ///
           pos(5) ring(0) size(small) region(fcolor(none) lcolor(black))) ///
    xtitle("First stage F-statistic") ytitle("{&beta}{subscript:k} estimate") ///
    graphregion(color(white)) plotregion(color(white)) xlabel(, nogrid) ylabel(, nogrid)

graph export "$figure/fig_rotemberg_bubble_`tag'_F.pdf", replace
graph export "$figure/fig_rotemberg_bubble_`tag'_F.png", replace

set scheme s2color
twoway (scatter Beta_pos Beta_neg F [aweight=abs_alpha], ///
            msymbol(Oh Dh) mcolor(navy maroon)), ///
    yline(`=b_overall', lpattern(dash) lcolor(black)) ///
    legend(label(1 "Positive Weights") label(2 "Negative Weights") ///
           pos(5) ring(0) size(small) region(fcolor(none) lcolor(black))) ///
    xtitle("First stage F-statistic") ytitle("{&beta}{subscript:k} estimate") ///
    graphregion(color(white)) plotregion(color(white)) xlabel(, nogrid) ylabel(, nogrid)

graph export "$figure/fig_rotemberg_bubble_`tag'_nocut.pdf", replace
graph export "$figure/fig_rotemberg_bubble_`tag'_nocut.png", replace

**********************************************************************
* 7-2. Panel A: Positive/negative weight summary (share = absolute-value share)
**********************************************************************
preserve
gen weight_type = cond(alpha_hat <= 0, "Negative", "Positive")
collapse (sum) sum=alpha_hat (mean) mean=alpha_hat, by(weight_type)
egen double tot = total(abs(sum))
gen double share = abs(sum) / tot
drop tot
format sum mean share %9.3f
export delimited using "$table/RotembergA_negpos_`tag'.csv", datafmt replace
restore

**********************************************************************
* 7-3. Panel B: Correlations among alpha_k, G_k, beta_k, F_k, Var(z_k)
**********************************************************************
corr alpha_hat Gk Beta F Var_zk
matrix C = r(C)
local vn : colnames C
local nv : word count `vn'

preserve
clear
svmat double C, names(col)
gen variable = ""
forvalues i = 1/`nv' {
    replace variable = word("`vn'", `i') in `i'
}
order variable
format alpha_hat-Var_zk %9.3f
export delimited using "$table/RotembergB_correlations_`tag'.csv", datafmt replace
restore

**********************************************************************
* 7-4. Panel D: Top 5 countries by |alpha_k|, excluding ZZZ
*      (Panel C from GPSS Table 1 is omitted: year-by-year alpha_k
*       patterns differ conceptually when LGA FE is not applicable)
**********************************************************************
preserve
drop if country=="ZZZ"
gsort -abs_alpha
keep in 1/5

gen str30 ci_95 = "N/A" if missing(ar_lb) | ar_lb<=-10+1e-6 | ar_ub>=10-1e-6
replace ci_95 = "(" + strtrim(string(ar_lb,"%9.3f")) + "," + strtrim(string(ar_ub,"%9.3f")) + ")" if ci_95==""

keep  country alpha_hat Gk Beta se_Beta ci_95 origin_share
order country alpha_hat Gk Beta se_Beta ci_95 origin_share
format alpha_hat Beta se_Beta origin_share %9.3f
format Gk %9.1e
export delimited using "$table/RotembergD_top5_`tag'.csv", datafmt replace
restore
**********************************************************************
* 7-5. Panel E: beta_k by positive/negative weight group
*      aw_sum = sum of alpha_k * beta_k (sums to b_overall across groups)
**********************************************************************
preserve
gen weight_type = cond(alpha_hat <= 0, "Negative", "Positive")
gen double ab = alpha_hat * Beta
collapse (sum) aw_sum=ab (mean) mean_beta=Beta, by(weight_type)
gen double share_beta = aw_sum / scalar(b_overall)
order weight_type aw_sum share_beta mean_beta
format aw_sum share_beta mean_beta %9.3f
export delimited using "$table/RotembergE_beta_negpos_`tag'.csv", datafmt replace
restore

log close
**********************************************************************
* END
**********************************************************************
/*
F: first-stage F statistic from OLS regression of the immigration share on the
   k-th instrument and controls (state FE, 2001 controls), clustered at the LGA level.
95% CI: weak-instrument-robust (Chernozhukov-Hansen 2008), grid -10 to 10 step 0.1;
        endpoints accurate to 0.1; N/A if unbounded within range.
Var(z_k): variance across LGAs of 1991 settlement share.
ZZZ ("born elsewhere"): included in estimation, Panels A/B/E; excluded from Panel D and figure.
*/
