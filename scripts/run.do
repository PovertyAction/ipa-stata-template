/*==============================================================================
RUNNER
================================================================================

Purpose:     Run the whole project, or one file, or just set up a session.

Inputs:      data/raw/<round>/survey.csv
Outputs:     everything the three pipelines produce

Usage:
  Whole project:   do "scripts/run.do"
                   just stata-run

  One file:        do "scripts/run.do" "00_cleaning/01_baseline/03_income"
                   just stata-script 00_cleaning/01_baseline/03_income
                   (path relative to scripts/, no .do extension)

                   A second argument is passed on to that file, so a master
                   that takes one still works through the runner:
                   do "scripts/run.do" "00_cleaning/00_master_cleaning" baseline

  Setup only:      do "scripts/run.do" setup
                   (same as running setup.do, then globals.do, by hand)
                   Sets up Stata, defines every global path and loads the
                   shared functions, then leaves you at the prompt to work
                   interactively.

Structure:
  This file only chains the three pipelines. Each has its own master and runs
  independently of the others:

    scripts/00_cleaning/00_master_cleaning.do     raw  -> clean, per round
    scripts/01_construct/00_master_construct.do   clean -> panel -> analysis data
    scripts/02_analysis/00_master_analysis.do     analysis data -> results warehouse
                                                  -> tables, figures

  Which rounds exist, and which topics are cleaned, is read from the folders
  and files under scripts/00_cleaning/. Nothing lists them.
  What the analysis estimates is set in 02_analysis/_specs.do.

==============================================================================*/

version 17

/*==============================================================================
                    SINGLE FILE MODE
==============================================================================*/

// Read the arguments BEFORE setting up, so that single-file mode can ask for
// quiet setup. Running one file should print that file's output, not a page
// of banners first.
//
// script_arg is whatever the file being run takes as its own argument: a round
// name for the cleaning master and its modules. Empty for a file that takes
// none, which includes the construct and analysis masters.
args script_to_run script_arg

if "`script_to_run'" != "" {
    global ipa_quiet "1"
}

// Set up the session (paths, settings, shared functions). Does nothing if it is
// already set up.
//
// setroot walks up from the working directory until it finds the .here marker;
// the cd that follows moves Stata there, so this file runs from any folder
// inside the project and no one has to cd by hand. search(.here) on purpose:
// setroot's default list also matches README.md and LICENSE, and subfolders
// here contain those, so the walk would stop short of the real root.
//
// setroot is user-written: ssc install setroot
if "${ipa_setup}" == "" {
    capture which setroot
    if _rc == 0 {
        setroot, verbose search(.here)
        qui cd "${root}"
    }
    else {
        di as error "setroot not installed (ssc install setroot)."
        di as text  "Continuing: Stata must already be in the project root."
    }
    do "scripts/setup.do"
}
if "${ipa_init}" == "" do "scripts/globals.do"

// "setup" as the argument: stop here and leave the session ready to use.
if "`script_to_run'" == "setup" exit

if "`script_to_run'" != "" {

    capture confirm file "${scripts}/`script_to_run'.do"
    if _rc != 0 {
        di as error "No such file: ${scripts}/`script_to_run'.do"
        di as text  _n "Give the path relative to scripts/, without .do. For example:"
        di as text  "    just stata-script 00_cleaning/01_baseline/03_income"
        di as text  "    just stata-script 02_analysis/03_results_warehouse"
        exit 601
    }

    di as text _n "{hline 70}"
    di as text "RUNNING: `script_to_run'.do"
    di as text "{hline 70}" _n

    do "${scripts}/`script_to_run'.do" "`script_arg'"

    di as text _n "{hline 70}"
    di as text "FINISHED: `script_to_run'.do"
    di as text "{hline 70}"

    exit
}

/*==============================================================================
                    FULL PIPELINE MODE
==============================================================================*/

capture log close master
log using "${logs}/run.log", replace text name(master)

// Set to 0 to skip a pipeline. Each pipeline also has its own switches.
local run_cleaning  = 1
local run_construct = 1
local run_analysis  = 1

di _n(2) "{hline 70}"
di "PROJECT PIPELINE"
di "{hline 70}"
di "Project : ${project_path}"
di "Rounds  : ${rounds}"
if "${skipped_rounds}" != "" di "Skipped  : ${skipped_rounds}  (no raw data yet)"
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
