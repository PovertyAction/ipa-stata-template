/*==============================================================================
MASTER: CONSTRUCT PIPELINE
================================================================================

Purpose:     Stack every round into a panel, then build the analysis variables
             once, over all rounds together.

Inputs:      ${data_clean}/<round>/clean_<round>.dta   (every round)
Outputs:     ${data_final}/panel.dta           (rounds appended, raw)
             ${data_final}/analysis_data.dta   (variables constructed)

Usage:
  do "do_files/01_construct/00_master_construct.do"
  just stata-construct

This pipeline is standalone: given clean round data on disk, it runs without
the cleaning pipeline being run in the same session.

HOW THIS MASTER DIFFERS FROM THE CLEANING MASTER:
  Cleaning modules each load their own data. Construct files do NOT: this
  master loads the panel once, each construct file adds variables to what is
  already in memory, and the master saves at the end. That is why construct
  files must never `use' or `clear'.

WHY CONSTRUCTION IS NOT DONE PER ROUND:
  Building an index or an outcome separately for each round risks the two
  rounds ending up with different definitions, which would contaminate every
  comparison between them. Appending first and constructing once removes that
  possibility structurally.

==============================================================================*/

version 17

// Optional argument: "noappend" skips step 1, which stacks the rounds into
// data/final/panel.dta.
//
// The scons build passes it, because scons builds panel.dta as a target of
// its own. Without this, running the master would re-create panel.dta, Stata
// would stamp the new save time inside it, scons would see the file it just
// checked as changed, and every run would rebuild the whole analysis.
// Running the master by hand passes nothing and appends as usual.
args step_arg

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

capture log close construct
log using "${logs}/construct.log", replace text name(construct)

/*==============================================================================
                            CONTROL SWITCHES
==============================================================================*/

local do_append    = 1
local do_construct = 1

// An argument of "noappend" overrides the switch above: the panel is taken as
// it is on disk. Anything else is a typo worth stopping for.
if "`step_arg'" != "" {
    if "`step_arg'" == "noappend" {
        local do_append = 0
    }
    else {
        di as error "Unknown argument: `step_arg'"
        di as text  "The only argument this file accepts is: noappend"
        exit 198
    }
}

// Construct files, in the order they run. Order matters: a later file may use
// variables an earlier one created. Add new files here.
// 02a_construct_treatment.do is a PLACEHOLDER that invents a random assignment
// so the template runs out of the box. Replace it with your real assignment.
// Names are given without the .do extension; the loop below appends it.
local construct_files "02a_construct_treatment 02b_construct_vars"

di _n(2) "{hline 70}"
di "CONSTRUCT PIPELINE"
di "{hline 70}"
di "Rounds          : ${rounds}"
di "Append rounds   : " cond(`do_append',    "YES", "NO")
di "Construct vars  : " cond(`do_construct', "YES", "NO")
di "Construct files : `construct_files'"
di "{hline 70}"

/*==============================================================================
                    STEP 1: BUILD THE PANEL
==============================================================================*/

if `do_append' {
    do "${construct}/01_append_rounds.do"
}

/*==============================================================================
                    STEP 2: CONSTRUCT VARIABLES ON THE PANEL
==============================================================================*/

if `do_construct' {

    // Load the panel ONCE. Every construct file then adds to what is in memory.
    use "${data_final}/panel.dta", clear

    foreach f of local construct_files {

        capture confirm file "${construct}/`f'.do"
        if _rc != 0 {
            di as error "Construct file not found: ${construct}/`f'.do"
            exit 601
        }

        di _n "{hline 70}"
        di "CONSTRUCT: `f'"
        di "{hline 70}"

        do "${construct}/`f'.do"

        // A construct file that cleared the data is the most likely mistake
        // in this pipeline, so check for it after every file rather than
        // discovering an empty dataset at the end.
        if _N == 0 {
            di as error "`f'.do left no data in memory."
            di as error "Construct files must not use `clear'. See the header of"
            di as error "01_construct/02b_construct_vars.do for the rules."
            exit 2000
        }
    }

    /*--------------------------------------------------------------------------
                            SAVE THE ANALYSIS DATASET
    --------------------------------------------------------------------------*/

    isid ${id} round_num
    sort ${id} round_num

    verify_keys ${id} round_num, signame("analysis_data")

    compress
    label data "Analysis panel, constructed `c(current_date)'"
    save "${data_final}/analysis_data.dta", replace

    di as result "Saved: ${data_final}/analysis_data.dta"
}

/*==============================================================================
                            DONE
==============================================================================*/

di _n(2) "{hline 70}"
di "CONSTRUCT COMPLETE"
di "Analysis data: ${data_final}/analysis_data.dta"
di "Log          : ${logs}/construct.log"
di "{hline 70}"

log close construct
