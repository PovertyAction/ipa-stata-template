/*==============================================================================
RUNNER
================================================================================

Purpose:     Run the whole project, or one file, or just set up a session.

Inputs:      data/raw/<round>/survey.csv
Outputs:     everything the three pipelines produce

Usage:
  Whole project:   do "do_files/00_run.do"
                   just stata-run

  One file:        do "do_files/00_run.do" "00_cleaning/01_baseline/03_income"
                   just stata-script 00_cleaning/01_baseline/03_income
                   (path relative to do_files/, no .do extension)

  Setup only:      do "do_files/_init.do"
                   Sets every global path and loads the shared functions, then
                   leaves you at the prompt to work interactively.

Structure:
  This file only chains the three pipelines. Each has its own master and runs
  independently of the others:

    do_files/00_cleaning/00_master_cleaning.do     raw  -> clean, per round
    do_files/01_construct/00_master_construct.do   clean -> panel -> analysis data
    do_files/02_analysis/00_master_analysis.do     analysis data -> tables, figures

  Which rounds exist, and which topics are cleaned, is read from the folders
  and files under do_files/00_cleaning/. Nothing lists them.
  What the analysis estimates is set in 02_analysis/_specs.do.

==============================================================================*/

version 17

/*==============================================================================
                    SINGLE FILE MODE
==============================================================================*/

// Read the argument BEFORE setting up, so that single-file mode can ask for
// quiet setup. Running one file should print that file's output, not a page
// of banners first.
args script_to_run

if "`script_to_run'" != "" {
    global ipa_quiet "1"
}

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
    di as text  "From a terminal in the project folder: just stata-run"
    exit 601
}
do "`ipa_p'/do_files/_init.do" "`ipa_p'"
/*----------------------------------------------------------------------------*/

if "`script_to_run'" != "" {

    capture confirm file "${scripts}/`script_to_run'.do"
    if _rc != 0 {
        di as error "No such file: ${scripts}/`script_to_run'.do"
        di as text  _n "Give the path relative to do_files/, without .do. For example:"
        di as text  "    just stata-script 00_cleaning/01_baseline/03_income"
        di as text  "    just stata-script 02_analysis/04_results"
        exit 601
    }

    di as text _n "{hline 70}"
    di as text "RUNNING: `script_to_run'.do"
    di as text "{hline 70}" _n

    do "${scripts}/`script_to_run'.do"

    di as text _n "{hline 70}"
    di as text "FINISHED: `script_to_run'.do"
    di as text "{hline 70}"

    exit
}

/*==============================================================================
                    FULL PIPELINE MODE
==============================================================================*/

capture log close master
log using "${logs}/00_run.log", replace text name(master)

// Set to 0 to skip a pipeline. Each pipeline also has its own switches.
local run_cleaning  = 1
local run_construct = 1
local run_analysis  = 1

di _n(2) "{hline 70}"
di "PROJECT PIPELINE"
di "{hline 70}"
di "Project : ${project_path}"
di "Rounds  : ${rounds}"
di "Cleaning  : " cond(`run_cleaning',  "YES", "NO")
di "Construct : " cond(`run_construct', "YES", "NO")
di "Analysis  : " cond(`run_analysis',  "YES", "NO")
di "{hline 70}"

/*------------------------------------------------------------------------------
    CHECK DEPENDENCIES
------------------------------------------------------------------------------*/

validate_paths

// Each round needs its raw export present before cleaning can start
local required_files ""
foreach r of global rounds {
    local required_files `"`required_files' "${data_raw}/`r'/survey.csv""'
}

validate_pipeline, ///
    files(`required_files') ///
    packages("estout reghdfe coefplot ietoolkit ipaclean")

/*------------------------------------------------------------------------------
    RUN THE PIPELINES
------------------------------------------------------------------------------*/

if `run_cleaning' {
    do "${cleaning}/00_master_cleaning.do"
}

if `run_construct' {
    do "${construct}/00_master_construct.do"
}

if `run_analysis' {
    do "${analysis}/00_master_analysis.do"
}

/*==============================================================================
                    DONE
==============================================================================*/

di _n(2) "{hline 70}"
di "PIPELINE COMPLETE"
di "  Clean data   : ${data_clean}"
di "  Analysis data: ${data_final}/analysis_data.dta"
di "  Tables       : ${tables}"
di "  Figures      : ${figures}"
di "  Logs         : ${logs}"
di "{hline 70}"

log close master
