/*==============================================================================
MASTER: ANALYSIS PIPELINE
================================================================================

Purpose:     Produce the summary statistics, regressions and figures specified
             in the pre-analysis plan.

Inputs:      ${data_final}/analysis_data.dta
Outputs:     the results warehouse in ${results}
             .tex tables in ${tables}
             .pdf figures in ${figures}
             (avoid writing a star-glob after a slash in a comment: Stata
              reads the two characters as the start of a nested comment)

Usage:
  Set up the session first, once per Stata session:
      do "scripts/run.do" setup

  do "scripts/02_analysis/00_master_analysis.do"
  just stata-analysis

This pipeline is standalone: given an analysis dataset on disk, it runs without
the cleaning or construct pipelines having run in the same session.

WHERE THE SPECIFICATION LIVES:
  _specs.do, loaded first, defines the treatment variable, the controls, the
  fixed effects, the clustering, the outcome families and the specifications.
  Analysis files refer to those globals and never define their own variable
  lists, so revising the pre-analysis plan means editing _specs.do, not
  editing six files.

ESTIMATION AND PRESENTATION ARE SEPARATE:
  03_results_warehouse.do estimates every pre-specified regression and stores
  the numbers in one dataset. 04_tables_main.do and the coefficient plot in
  05_figures.do read that dataset instead of estimating anything, so a number
  in a table, a figure and a report always comes from the same row and no
  regression is run twice. 06_robustness.do still estimates its own variants;
  those are not in the warehouse yet.

==============================================================================*/

version 17

// run.do sets up the session: it finds the project root, moves Stata there,
// defines every path global and loads the shared functions. It is the one file
// that knows how to do that, so run it first and then come back here. Stop
// with a clear message if that has not happened.
if "${ipa_init}" == "" di as error "Session not set up. Run first: do scripts/run.do setup"
assert "${ipa_init}" != ""

capture log close analysis
log using "${logs}/analysis.log", replace text name(analysis)

// The specification, loaded once for the whole pipeline
do "${analysis}/_specs.do"

/*==============================================================================
                            CHECK INPUT EXISTS
==============================================================================*/

capture confirm file "${data_final}/analysis_data.dta"
if _rc != 0 {
    di as error "Missing ${data_final}/analysis_data.dta"
    di as text  "Run the construct pipeline first:"
    di as text  `"    do "scripts/01_construct/00_master_construct.do""'
    log close analysis
    exit 601
}

/*==============================================================================
                            CONTROL SWITCHES
==============================================================================*/

// One switch per analysis file, named and listed in file-number order.
local do_balance      = 1
local do_descriptives = 1
local do_warehouse    = 1
local do_tables       = 1
local do_figures      = 1
local do_robustness   = 1

di _n(2) "{hline 70}"
di "ANALYSIS PIPELINE"
di "{hline 70}"
di "Treatment       : ${treatment}"
di "Controls        : ${controls}"
di "Fixed effects   : ${fe}"
di "Clustered on    : ${cluster}"
di "Outcome families: ${families}"
di "{hline 70}"
di "Balance         : " cond(`do_balance',      "YES", "NO")
di "Descriptives    : " cond(`do_descriptives', "YES", "NO")
di "Results warehouse:" cond(`do_warehouse',    "YES", "NO")
di "Main tables     : " cond(`do_tables',       "YES", "NO")
di "Figures         : " cond(`do_figures',      "YES", "NO")
di "Robustness      : " cond(`do_robustness',   "YES", "NO")
di "{hline 70}"

/*==============================================================================
                            RUN
==============================================================================*/

// Files run in file-number order. Each one loads the dataset it needs itself,
// so any file can also be run on its own through run.do.
//
// One real dependency: the main tables and figure 2 read the results
// warehouse, so it has to exist by the time they run.

if `do_balance'      do "${analysis}/01_balance.do"
if `do_descriptives' do "${analysis}/02_descriptives.do"
if `do_warehouse'    do "${analysis}/03_results_warehouse.do"

// Running with the warehouse switched off is fine as long as a previous run
// left one on disk. Say so clearly rather than failing inside a table file.
if (`do_tables' | `do_figures') & !`do_warehouse' {
    capture confirm file "${results}/${warehouse}.dta"
    if _rc != 0 {
        di as error "Missing ${results}/${warehouse}.dta"
        di as text  "The tables and figures are built from it. Either set"
        di as text  "local do_warehouse = 1 above, or run:"
        di as text  `"    do "scripts/02_analysis/03_results_warehouse.do""'
        log close analysis
        exit 601
    }
}

if `do_tables'       do "${analysis}/04_tables_main.do"
if `do_figures'      do "${analysis}/05_figures.do"
if `do_robustness'   do "${analysis}/06_robustness.do"

/*==============================================================================
                            DONE
==============================================================================*/

di _n(2) "{hline 70}"
di "ANALYSIS COMPLETE"
di "Warehouse: ${results}/${warehouse}.dta"
di "Tables   : ${tables}"
di "Figures  : ${figures}"
di "Log      : ${logs}/analysis.log"
di "{hline 70}"

log close analysis
