***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment?
* File   : rotem_longdiff_highsk.do
* Purpose: Rotemberg weight decomposition (Goldsmith-Pinkham, Sorkin &
*          Swift 2020) of the shift-share immigration IV for the
*          high-skill employment share outcome; long-difference version
*          (N = 496 LGAs, 2001–2021)
*          Controls match main spec: oldshare_01, bachshare_01, state FE
* Input  : Data final/ABS_XY_final.dta, Data cleaned/COB1991_v*.dta
* Output : Output/Rotemberg_ld_highsk_results.dta, summary table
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

	adopath ++ "/Users/ihuila/ado"        // ado 호출 
	which ch_weak                         
	which bartik_weight 
**********************************************************************
local y   ld_highsk_share1t    // outcome varaible 
local tag ld_highsk            // 출력 파일 접미사

global ld_demo oldshare_01 bachshare_01
local KLIST CAN CHN DEU EGY FJI GBR GRC HKG IDN IND IRL IRN IRQ ITA JPN KOR LBN LKA MYS NLD NZL PHL POL SGP THA USA VNM ZAF ZZZ

capture log close
log using "$output/Log/Rotemberg_`tag'.smcl", replace

**********************************************************************
* 1. 데이터: share91<k>, g_kt<k>(1991 N_k용), ldg_kt<k> + Y, ldXit, ldZit, control
**********************************************************************
use "$data/ABS_immi_rotem.dta", clear
keep LGAFINAL21 year pop_i91 share91* g_kt* ldg_kt*                  // [LD] ldg_kt* 추가
drop share91AUS
merge 1:1 LGAFINAL21 year using "$final/ABS_XY_final.dta", assert(3) nogen

* 1991년 국가별 전국 이민자 수 N_k,1991 -> Panel D origin share용 (표본 자르기 전에 저장)
foreach k of local KLIST {
    quietly summarize g_kt`k' if year==1991
    assert r(N) > 0 & r(sd) < 1e-6
    scalar N91_`k' = r(mean)
}

* [LD] 2021년 행만 사용 + 메인 표와 동일한 표본 (결측 정렬)
keep if year==2021
egen state_id = group(state)
gen byte smp = !missing(`y', ldXit, ldZit, oldshare_01, bachshare_01, state_id)
keep if smp
count
di as result "LD Rotemberg sample N = " r(N)

**********************************************************************
* 2. 국가별 조각 z_<k> = share91_k * ldg_kt_k / pop_i91,  Z = Σ_k z_<k>
**********************************************************************
foreach k of local KLIST {
    gen double z_`k' = share91`k' * ldg_kt`k' / pop_i91              // [LD]
}

local zlist ""
local glist ""
foreach k of local KLIST {
    gen double zs_`k' = share91`k' / pop_i91        // z: share
    gen double gs_`k' = ldg_kt`k'                   // weightstub: shift g_k
    local zlist `zlist' zs_`k'
    local glist `glist' gs_`k'
}

egen double Zrebuilt = rowtotal(z_*)

* [검산1] 직접 만든 Z가 메인 분석의 ldZit와 같은 변수인지
gen double dz = Zrebuilt - ldZit                                     // [LD]
summarize dz
assert abs(dz) < 1e-5
drop dz
**********************************************************************
* 3. residualize  FWL: state FE + $ld_demo 를 미리 제거 -> 잔차 변수명 끝에 _r
**********************************************************************
xi i.state          
capture program drop fwl
program define fwl
    syntax varlist
    foreach v of local varlist {
        quietly areg `v' $ld_demo, absorb(state_id)                  // [LD]
        quietly predict double `v'_r, residuals
    }
end

fwl `y' ldXit Zrebuilt
foreach k of local KLIST {
    fwl z_`k'
}

**********************************************************************
* 4. 전체 Bartik 계수 (잔차 회귀) + [검산2] 메인 LD 2SLS(full model)와 같은지
**********************************************************************
ivreg2 `y'_r (ldXit_r = Zrebuilt_r), cluster(LGAFINAL21) robust
scalar b_overall = _b[ldXit_r]

gen double zx = Zrebuilt_r * ldXit_r
quietly summarize zx
scalar denom = r(sum)                       // alpha의 분모 = Z'x
drop zx

ivreg2 `y' (ldXit = ldZit) _Istate_* $ld_demo, cluster(LGAFINAL21) robust     // 메인 스펙
di as result "main ivreg2 = " %10.6f _b[ldXit] "   vs  b_overall = " %10.6f b_overall
assert reldif(_b[ldXit], b_overall) < 1e-4

**********************************************************************
* 4b. GPSS bartik_weight.ado 로 alpha_k, beta_k, G_k 계산
**********************************************************************
bartik_weight, z(`zlist') weightstub(`glist') x(ldXit) y(`y') ///
               controls($ld_demo) absorb(state_id)
matrix A  = r(alpha)
matrix B  = r(beta)
matrix GG = r(G)

**********************************************************************
* 5. 국가 루프: alpha_k, beta_k, se, F, g_k, Sd(z_k)
**********************************************************************
tempfile res
postfile P str5 country double(alpha_hat Beta se_Beta F KPF CDF Gk Var_zk N91) using `res'

local i = 0
foreach k of local KLIST {
    local ++i

    * GPSS bartik_weight 결과
    scalar s_alpha = A[`i',1]
    scalar s_b     = B[`i',1]
    scalar s_g     = GG[`i',1]

    * [검산] 직접 FWL로 구한 alpha_k와 GPSS ado의 alpha_k 비교
    gen double zx = z_`k'_r * ldXit_r
    quietly summarize zx
    assert reldif(s_alpha, r(sum)/denom) < 1e-5
    drop zx

    * 메인 스펙 full-model IV: beta 검산 + SE (+ KPF, CDF는 참고용)
    quietly ivreg2 `y' (ldXit = z_`k') _Istate_* $ld_demo, cluster(LGAFINAL21) robust
    assert reldif(s_b, _b[ldXit]) < 1e-5
    scalar s_se  = _se[ldXit]
    scalar s_kpf = e(widstat)
    scalar s_cdf = e(cdf)

    * F_k: GPSS 복제 코드와 같은 방식 (1단계 OLS, cluster F)
    quietly regress ldXit z_`k' _Istate_* $ld_demo, vce(cluster LGAFINAL21)
    quietly test z_`k'
    scalar s_F = r(F)
	
	* Var(z_k): share91_k 의 LGA 간 분산
	quietly summarize share91`k'
	scalar s_vz = r(Var)          // r(sd) → r(Var)

    post P ("`k'") (s_alpha) (s_b) (s_se) (s_F) (s_kpf) (s_cdf) (s_g) (s_vz) (N91_`k')
}
postclose P

**********************************************************************
* 5b. weak-IV robust 95% CI (GPSS ch_weak, 범위 -10~10), 전체 국가
**********************************************************************
local arfile "$interim/ABS/Rotemberg/AR_`tag'.dta"
postfile Q str5 country double(ar_lb ar_ub) using "`arfile'", replace
foreach k of local KLIST {
    ch_weak, p(.05) beta_range(-10(.1)10) y(`y') x(ldXit) z(z_`k') ///
             controls($ld_demo _Istate_*) cluster(LGAFINAL21)
    post Q ("`k'") (r(beta_min)) (r(beta_max))
}
postclose Q

**********************************************************************
* 6. 결과 파일 + [검산3] Σα=1, [검산4] Σαβ = b_overall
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
save "$interim/ABS/Rotemberg/Rotemberg_`tag'_results.dta", replace
export delimited using "$output/Table2/RotembergAll_`tag'.csv", replace

**********************************************************************
* 7-1. Bubble plot (GPSS Figure 형식): beta_k vs first-stage F, 점 크기 = |alpha_k|
*   F >= 5 만 표시 (GPSS와 동일), ZZZ 점은 그림에서만 제외 (계산·표에는 포함)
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

graph export "$output/Figure/fig_rotemberg_bubble_`tag'_F.pdf", replace
graph export "$output/Figure/fig_rotemberg_bubble_`tag'_F.png", replace
**********************************************************************
* 7-2. Panel A: 음/양 weight 요약 (Share = 절댓값 비중)
**********************************************************************
preserve
gen weight_type = cond(alpha_hat <= 0, "Negative", "Positive")
collapse (sum) sum=alpha_hat (mean) mean=alpha_hat, by(weight_type)
egen double tot = total(abs(sum))
gen double share = abs(sum) / tot
drop tot
format sum mean share %9.3f
export delimited using "$output/Table2/RotembergA_negpos_`tag'.csv", datafmt replace
restore

**********************************************************************
* 7-3. Panel B: alpha_k, g_k, beta_k, F_k, Var(z_k) 상관관계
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
export delimited using "$output/Table2/RotembergB_correlations_`tag'.csv", datafmt replace
restore

**********************************************************************
* 7-4. Panel D: ZZZ 제외 |alpha| 상위 5개국
*   (GPSS Table 1의 Panel C(연도별 alpha)는 생략: LGA FE 수준 패널에서는
*    초기 연도 음수/후기 연도 양수로 기계적으로 나와 해석이 GPSS와 다름)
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
export delimited using "$output/Table2/RotembergD_top5_`tag'.csv", datafmt replace
restore
**********************************************************************
* 7-5. Panel E: 양/음 weight 국가의 beta_k
*   aw_sum     = Σ alpha_k beta_k (두 행 합 = b_overall)
*   share_beta = aw_sum / b_overall,  mean_beta = 그룹 내 beta_k 단순평균
**********************************************************************
preserve
gen weight_type = cond(alpha_hat <= 0, "Negative", "Positive")
gen double ab = alpha_hat * Beta
collapse (sum) aw_sum=ab (mean) mean_beta=Beta, by(weight_type)
gen double share_beta = aw_sum / scalar(b_overall)
order weight_type aw_sum share_beta mean_beta
format aw_sum share_beta mean_beta %9.3f
export delimited using "$output/Table2/RotembergE_beta_negpos_`tag'.csv", datafmt replace
restore

log close
**********************************************************************
* END
**********************************************************************
/*
F: first-stage F statistic from OLS regression of the immigration share on the k-th instrument and controls (state FE, 2001 controls), clustered at the LGA level.
95% CI: weak-instrument-robust (Chernozhukov–Hansen 2008), grid −10 to 10 with step 0.1; endpoints accurate to 0.1; N/A if unbounded within the range.
Var(z_k): variance across LGAs of 1991 share.
ZZZ ("born elsewhere" group): included in estimation, panels A, B, E; excluded from Panel D and the figure
*/
