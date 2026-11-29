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
│   ├── run_all_cleaning.do       # Master script: runs all cleaning steps in order
│   ├── run_all_analysis.do       # Master script: runs all analysis steps in order
│   ├── Cleaning/
│   │   ├── X/
│   │   │   ├── m_COBdtas2001.do  # Parse 2001 Census COB files (1991, 1996, 2001)
│   │   │   ├── m_COBdtas2016.do  # Parse 2016 Census COB files (2006, 2011, 2016)
│   │   │   ├── m_COBdtas2021.do  # Parse 2021 Census COB files (2021)
│   │   │   ├── m_COBdtas.do      # Append COB files; build 1991 settlement shares
│   │   │   ├── make_IV.do        # Construct immigrant share (Xit) and shift-share IV (Zit)
│   │   │   └── make_Rotemberg.do # Build share91 × g_kt panel for Rotemberg decomposition
│   │   ├── Y/
│   │   │   ├── T01_total/        # Total population and age distribution
│   │   │   ├── T2231_edu/        # Educational attainment (bachelor-degree share)
│   │   │   ├── T2433_labor/      # Labor force status (employment, unemployment)
│   │   │   └── T2635_skill/      # Occupation by skill level (high/mid/low-skill shares)
│   │   └── merge_XY_ABS.do       # Merge outcomes with Xit/Zit; build final analysis dataset
│   ├── Analysis/
│   │   ├── Main_longdiff.do      # Main IV regression tables (Tables 1–5)
│   │   └── Figure_longdiff.do    # First-stage figure and FWL verification
│   └── GPSSweight/
│       ├── rotem_longdiff_highsk.do  # Rotemberg decomposition, high-skill outcome
│       └── rotem_longdiff_midsk.do   # Rotemberg decomposition, mid-skill outcome
├── Data raw/           # Not included (see Data availability below)
├── Data cleaned/       # Not included
├── Data interim/       # Not included
├── Data final/         # Not included
└── Output/             # Not included
```

---

## Run order

The two master scripts run everything in the correct order:

```stata
do "Dofile/run_all_cleaning.do"   // Steps 1–3 below
do "Dofile/run_all_analysis.do"   // Steps 4–6 below
```

For step-by-step execution:

| Step | Script | Purpose |
|------|--------|---------|
| 1a | `Cleaning/X/m_COBdtas2001.do` | Parse 2001 Census COB files |
| 1b | `Cleaning/X/m_COBdtas2016.do` | Parse 2016 Census COB files |
| 1c | `Cleaning/X/m_COBdtas2021.do` | Parse 2021 Census COB files |
| 1d | `Cleaning/X/m_COBdtas.do` | Append COB files; build 1991 settlement shares |
| 1e | `Cleaning/X/make_IV.do` | Construct Xit and Zit |
| 1f | `Cleaning/X/make_Rotemberg.do` | Build Rotemberg decomposition input |
| 2a–d | `Cleaning/Y/T*/T*_from*.do` + `T*_append.do` | Clean each outcome table |
| 3 | `Cleaning/merge_XY_ABS.do` | Merge all outcomes with X/Z; build final dataset |
| 4 | `Analysis/Main_longdiff.do` | Main IV regression tables |
| 5 | `Analysis/Figure_longdiff.do` | First-stage figure |
| 6 | `GPSSweight/rotem_longdiff_*.do` | Rotemberg weight decomposition |

Before running, set `global main` in `run_all_cleaning.do` and `run_all_analysis.do`
to your local project directory.

---

## Software and packages

- **Stata 18**

Required packages:

| Package | Installation | Purpose |
|---------|-------------|---------|
| `ivreg2` | `ssc install ivreg2` | IV estimation with robust/cluster SEs |
| `ranktest` | `ssc install ranktest` | Kleibergen-Paap rank test (dependency of ivreg2) |
| `esttab` / `estout` | `ssc install estout` | Table export |
| `bartik_weight` | see below | Rotemberg weight decomposition (GPSS 2020) |
| `ch_weak` | see below | Weak-IV robust confidence intervals (GPSS 2020) |

`bartik_weight` and `ch_weak` are not on SSC. Install from the GPSS 2020 replication
package (Goldsmith-Pinkham, Sorkin, and Swift 2020,
[github.com/paulgp/bartik-weight](https://github.com/paulgp/bartik-weight)):

```stata
net install bartik_weight, from("https://raw.githubusercontent.com/paulgp/bartik-weight/master/code/")
```

---

## Data availability

| Source | Description | Availability |
|--------|-------------|--------------|
| ABS Census 2001–2021 (TableBuilder) | Country of birth, occupation, education, labor force status by LGA | [ABS TableBuilder](https://www.abs.gov.au/statistics/microdata-tablebuilder/tablebuilder) (free registration required) |
| ABS LGA concordance | LGAFINAL21 crosswalk across census vintages | Derived from [ASGS](https://www.abs.gov.au/geography/australian-statistical-geography-standard-asgs) or available from ABS on request |

The raw ABS microdata cannot be redistributed. All intermediate and final
datasets are excluded from this repository. Replicators must obtain the raw data
from ABS TableBuilder and set `global main` in each master script to their local
project directory before running.

---

## Reference

Goldsmith-Pinkham, P., Sorkin, I., & Swift, H. (2020). Bartik instruments: What,
when, why, and how. *American Economic Review*, 110(8), 2586–2624.
Replication code: [github.com/paulgp/bartik-weight](https://github.com/paulgp/bartik-weight)

---

## Contact

Heera Lee — [github.com/HeeraLee-Econ](https://github.com/HeeraLee-Econ)
