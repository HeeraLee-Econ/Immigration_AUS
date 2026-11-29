# Which Origin Countries Drive the Effect of Immigration on Employment? Evidence from Australia

Heera Lee, Jun Sung Kim, and Liang Choon Wang

**Working paper:** https://heeralee-econ.github.io/WorkingPaper/Immigration.pdf

---

## Overview

This repository contains replication code for an LGA (Local Government Area)–level
analysis of how immigration affects the employment structure in Australia. The study
uses a shift-share (Bartik) instrument constructed from 1991 settlement patterns of
29 origin-country groups, covering 496 LGAs over 2001–2021. The key contribution
is a Rotemberg weight decomposition (Goldsmith-Pinkham, Sorkin, and Swift 2020)
showing that India and China together account for nearly half of the identifying
variation.

Main findings: immigration raises the share of high-skill (high-wage) occupations
and lowers the share of middle-skill occupations; no detectable effect on the
unemployment rate.

---

## Folder structure

```
AUS_immigration/
├── Dofile/
│   ├── cleaning/
│   │   ├── ABS/
│   │   │   ├── m_COBdtas.do          # Import ABS COB tables; build settlement shares
│   │   │   ├── make_IV.do            # Construct Xit and Zit (shift-share X and IV)
│   │   │   └── make_Rotemberg.do     # Rotemberg weight construction (GPS 2020)
│   │   ├── Y/
│   │   │   ├── T01_total/            # Total population and demographic shares
│   │   │   ├── T02_median/           # Median income and rent
│   │   │   ├── T04_marriage/         # Marital status; sex ratio
│   │   │   ├── T2231_edu/            # Educational attainment (bachelor+ share)
│   │   │   ├── T2433_labor/          # Labor force status (employment, unemployment)
│   │   │   └── T2635_skill/          # Occupation (high/mid/low-skill shares)
│   │   └── merge_XY_ABS.do          # Merge all Y and X/Z; construct final dataset
│   ├── analysis/
│   │   ├── ABS_main_longdiff.do      # Main results: long difference (Table 2, 3)
│   │   ├── ABS_main_stacked.do       # Main results: stacked 10-year diff (Table 4)
│   │   ├── ABS_main_stock.do         # Robustness: immigrant stock specification
│   │   ├── ABS_test_longdiff.do      # IV diagnostics and robustness tests
│   │   └── ABS_figure_longdiff.do    # Figures, reduced form, balance (Tables 6-10)
│   ├── GPSSweight/
│   │   ├── rotem_longdiff_highsk.do  # Rotemberg decomposition, high-skill outcome
│   │   └── rotem_longdiff_midsk.do   # Rotemberg decomposition, mid-skill outcome
│   └── GPSS replication/
│       ├── make_rotemberg_summary_ADH.do   # GPS 2020 replication (ADH application)
│       └── make_rotemberg_summary_BAR.do   # GPS 2020 replication (Bartik application)
├── Data raw/           # Not included (see Data availability below)
├── Data cleaned/       # Not included
├── Data interim/       # Not included
├── Data final/         # Not included
└── Output/             # Not included
```

---

## Run order

| Step | Script | Purpose |
|------|--------|---------|
| 1 | `Dofile/cleaning/ABS/m_COBdtas.do` | Import ABS Census COB tables; build 1991 base-year settlement shares |
| 2 | `Dofile/cleaning/ABS/make_IV.do` | Construct immigrant share (Xit) and shift-share IV (Zit) |
| 3 | `Dofile/cleaning/Y/T*/T*_append.do` | Append and clean each outcome table (run all 6) |
| 4 | `Dofile/cleaning/merge_XY_ABS.do` | Merge outcomes with Xit/Zit; build final analysis dataset |
| 5 | `Dofile/analysis/ABS_main_*.do` | Main IV regression tables |
| 6 | `Dofile/analysis/ABS_figure_longdiff.do` | IV diagnostics, figures, robustness tables |
| 7 | `Dofile/GPSSweight/rotem_longdiff_*.do` | Rotemberg weight decomposition |

---

## Software and packages

- **Stata** 17 or later

Required user-written packages (install with `ssc install <name>`):

| Package | Purpose |
|---------|---------|
| `ivreg2` | IV estimation with robust/cluster SEs |
| `ranktest` | Kleibergen-Paap rank test |
| `weakivtest` | Weak-IV test statistics |
| `esttab` / `estout` | Table export |

---

## Data availability

| Source | Description | Availability |
|--------|-------------|--------------|
| ABS Census 2001-2021 (TableBuilder) | Country of birth, occupation, education, labor force status by LGA | Available via [ABS TableBuilder](https://www.abs.gov.au/statistics/microdata-tablebuilder/tablebuilder) (free registration required) |
| ABS LGA concordance | LGAFINAL21 crosswalk across census vintages | Provided by ABS on request or derived from [ASGS](https://www.abs.gov.au/geography/australian-statistical-geography-standard-asgs) |
| GPS 2020 replication data | ADH and Bartik data for Rotemberg weight verification | Available from [Goldsmith-Pinkham's GitHub](https://github.com/paulgp/bartik-weight) |

The raw ABS microdata cannot be redistributed. All intermediate and final
datasets are excluded from this repository. Replicators must obtain the raw data
from the sources above and set `global main` in each script to their local project
directory before running.

---

## Contact

Heera Lee — [github.com/HeeraLee-Econ](https://github.com/HeeraLee-Econ)
