***********************************************************************
* Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia
* File   : run_all_analysis.do
* Purpose: Master analysis script — runs all regression and figure scripts
*          to reproduce all tables and figures in the paper
* Input  : Data final/ABS_XY_final.dta
*          Data cleaned/ABS_immi_rotem.dta
* Output : Output/Table/Table1_longdiff.csv through Table5_pretrend_longdiff.csv
*          Output/Table/RotembergAll/A/B/D/E_ld_highsk/midsk.csv
*          Output/Figure/fig_firststage_longdiff.pdf/.png
*          Output/Figure/fig_rotemberg_bubble_ld_highsk/midsk_F.pdf/.png
*          Output/Log/[name].smcl
* Author : Heera Lee
* Updated: 2026/11
*
* NOTE: Run run_all_cleaning.do first to build the input datasets.
*       Requires bartik_weight.ado and ch_weak.ado in Stata's ado path.
***********************************************************************
clear all
set more off

* ===== Set project root path =====
global main "/Users/ihuila/Research/AUS_immigration"
global raw     "${main}/Data raw"
global data    "${main}/Data cleaned"
global interim "${main}/Data interim"
global final   "${main}/Data final"
global output  "${main}/Output"
global table   "${main}/Output/Table"
global figure  "${main}/Output/Figure"
global log     "${main}/Output/Log"

capture mkdir "$output"
capture mkdir "$table"
capture mkdir "$figure"
capture mkdir "$log"

***********************************************************************
* ===== STEP 1: Main regression tables (Tables 1–5) =====
***********************************************************************
do "${main}/Dofile/Analysis/Main_longdiff.do"

***********************************************************************
* ===== STEP 2: First-stage figure =====
***********************************************************************
do "${main}/Dofile/Analysis/Figure_longdiff.do"

***********************************************************************
* ===== STEP 3: Rotemberg weight decomposition =====
***********************************************************************
* High-skill employment share
do "${main}/Dofile/GPSSweight/rotem_longdiff_highsk.do"

* Middle-skill employment share
do "${main}/Dofile/GPSSweight/rotem_longdiff_midsk.do"

di as result "run_all_analysis.do complete"
