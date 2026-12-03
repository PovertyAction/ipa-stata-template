/*==============================================================================
MASTER: ANALYSIS PIPELINE
================================================================================

Purpose:     Produce the summary statistics, regressions and figures specified
             in the pre-analysis plan.

Inputs:      ${data_final}/analysis_data.dta
Outputs:     .tex tables in ${tables}
             .pdf figures in ${figures}
             (avoid writing a star-glob after a slash in a comment: Stata
              reads the two characters as the start of a nested comment)

Usage:
  do "do_files/02_analysis/00_master_analysis.do"
  just stata-analysis

This pipeline is standalone: given an analysis dataset on disk, it runs without
the cleaning or construct pipelines having run in the same session.

WHERE THE SPECIFICATION LIVES:
  _specs.do, loaded first, defines the treatment variable, the controls, the
  fixed effects, the clustering and the outcome families. Analysis files refer
  to those globals and never define their own variable lists, so revising the
  pre-analysis plan means editing _specs.do, not editing six files.

==============================================================================*/

version 17

/*------------------------------------------------------------------------------
    PROJECT BOOTSTRAP
------------------------------------------------------------------------------*/
local ipa_p "`c(pwd)'"
forvalues i = 1/10 {
    capture confirm file "`ipa_p'/do_files/_init.do"
    if _rc == 0 continue, break
    local ipa_p "`ipa_p'/.."
}
capture confirm file "`ipa_p'/do_files/_init.do"
if _rc != 0 {
    di as error "Could not find the project from `c(pwd)'."
    di as text  `"In Stata: cd "C:/path/to/ipa-stata-template" and run this file again."'
    exit 601
}
do "`ipa_p'/do_files/_init.do" "`ipa_p'"
/*----------------------------------------------------------------------------*/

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
    di as text  `"    do "do_files/01_construct/00_master_construct.do""'
    log close analysis
    exit 601
}

/*==============================================================================
                            CONTROL SWITCHES
==============================================================================*/

// One switch per analysis file, named and listed in file-number order.
local do_balance      = 1
local do_descriptives = 1
local do_figures      = 1
local do_results      = 1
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
di "Figures         : " cond(`do_figures',      "YES", "NO")
di "Main results    : " cond(`do_results',      "YES", "NO")
di "Robustness      : " cond(`do_robustness',   "YES", "NO")
di "{hline 70}"

/*==============================================================================
                            RUN
==============================================================================*/

// Files run in file-number order. Each one loads analysis_data.dta itself and
// stands alone, so the order is for readability, not for dependencies.
if `do_balance'      do "${analysis}/01_balance.do"
if `do_descriptives' do "${analysis}/02_descriptives.do"
if `do_figures'      do "${analysis}/03_figures.do"
if `do_results'      do "${analysis}/04_results.do"
if `do_robustness'   do "${analysis}/05_robustness.do"

/*==============================================================================
                            DONE
==============================================================================*/

di _n(2) "{hline 70}"
di "ANALYSIS COMPLETE"
di "Tables : ${tables}"
di "Figures: ${figures}"
di "Log    : ${logs}/analysis.log"
di "{hline 70}"

log close analysis
