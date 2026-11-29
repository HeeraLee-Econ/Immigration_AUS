***********************************************************************
* Which Origins Drive Estimates of Immigration's Employment Effects? Evidence from Australia
* File   : run_all_cleaning.do
* Purpose: Master cleaning script — runs all data construction steps in order
*          to produce the final analysis dataset from raw data
* Input  : (see individual scripts for data sources)
* Output : Data final/ABS_XY_final.dta
*          Data cleaned/ABS_immi_rotem.dta (Rotemberg decomposition inputs)
* Author : Heera Lee
* Updated: 2026-11-30
*
* NOTE: Before running, set the global main path in this file.
*       All child scripts inherit the path via do-file arguments; there is
*       no need to edit paths in the individual scripts.
*
* REQUIRED PACKAGES (install once in Stata before running):
*   net install bartik_weight, ...  (GPSS 2020 replication ado)
*   net install ch_weak, ...        (GPSS 2020 replication ado)
*   ssc install ivreg2
*   ssc install ranktest
***********************************************************************
clear all
set more off

* ===== Set project root path =====
global main "/ENTER_YOUR_PROJECT_PATH"
global raw     "${main}/Data raw"
global data    "${main}/Data cleaned"
global interim "${main}/Data interim"
global final   "${main}/Data final"
global table   "${main}/Output/Table"
global figure  "${main}/Output/Figure"
global log     "${main}/Output/Log"

* Create output directories if they do not exist
capture mkdir "$interim/X"
capture mkdir "$interim/X/2001"
capture mkdir "$interim/X/2016"
capture mkdir "$interim/X/2021"
capture mkdir "$interim/X/Rotemberg"
capture mkdir "$interim/Y"
capture mkdir "$interim/Y/T01"
capture mkdir "$interim/Y/T01/2006"
capture mkdir "$interim/Y/T01/2021"
capture mkdir "$interim/Y/T2433"
capture mkdir "$interim/Y/T2433/2021"
capture mkdir "$interim/Y/T2231"
capture mkdir "$interim/Y/T2231/2006"
capture mkdir "$interim/Y/T2231/2021"
capture mkdir "$interim/Y/T2635"
capture mkdir "$interim/Y/T2635/2006"
capture mkdir "$interim/Y/T2635/2021"
capture mkdir "$interim/Rotemberg"
capture mkdir "${main}/Output"
capture mkdir "$table"
capture mkdir "$figure"
capture mkdir "$log"

***********************************************************************
* ===== STEP 1: X — Parse country-of-birth Census files by vintage =====
***********************************************************************
* 1a. Parse 2001 Census LGA files (years 1991, 1996, 2001)
do "${main}/Dofile/Cleaning/X/m_COBdtas2001.do"

* 1b. Parse 2016 Census LGA files (years 2006, 2011, 2016)
do "${main}/Dofile/Cleaning/X/m_COBdtas2016.do"

* 1c. Parse 2021 Census LGA files (year 2021)
do "${main}/Dofile/Cleaning/X/m_COBdtas2021.do"

* 1d. Append all years → build Xit and Zit (stock, FD, LD)
do "${main}/Dofile/Cleaning/X/make_IV.do"

* 1e. Build Rotemberg decomposition input file (share91 x g_kt panel)
do "${main}/Dofile/Cleaning/X/make_Rotemberg.do"

***********************************************************************
* ===== STEP 2: Y — Parse outcome Census tables =====
***********************************************************************
* 2a. T01 — Total population and age distribution
do "${main}/Dofile/Cleaning/Y/T01_total/T01_from2006.do"
do "${main}/Dofile/Cleaning/Y/T01_total/T01_from2021.do"
do "${main}/Dofile/Cleaning/Y/T01_total/T01_append.do"

* 2b. T02 — Median income
do "${main}/Dofile/Cleaning/Y/T02_median/T02_from2006.do"
do "${main}/Dofile/Cleaning/Y/T02_median/T02_from2021.do"
do "${main}/Dofile/Cleaning/Y/T02_median/T02_append.do"

* 2c. T22/T31 — Education attainment (bachelor-degree share)
do "${main}/Dofile/Cleaning/Y/T2231_edu/T22_from2006.do"
do "${main}/Dofile/Cleaning/Y/T2231_edu/T31_from2021.do"
do "${main}/Dofile/Cleaning/Y/T2231_edu/T2231_append.do"

* 2d. T24/T33 — Labor force status (employment, unemployment)
do "${main}/Dofile/Cleaning/Y/T2433_labor/T24_from2006.do"
do "${main}/Dofile/Cleaning/Y/T2433_labor/T33_from2021.do"
do "${main}/Dofile/Cleaning/Y/T2433_labor/T2433_append.do"

* 2e. T26/T35 — Occupation by skill level
do "${main}/Dofile/Cleaning/Y/T2635_skill/T26_from2006.do"
do "${main}/Dofile/Cleaning/Y/T2635_skill/T35_from2021.do"
do "${main}/Dofile/Cleaning/Y/T2635_skill/T2635_append.do"

***********************************************************************
* ===== STEP 3: Merge X and Y → final analysis dataset =====
***********************************************************************
do "${main}/Dofile/Cleaning/merge_XY_ABS.do"

di as result "run_all_cleaning.do complete — final dataset: $final/ABS_XY_final.dta"
