/*==============================================================================
MASTER: CONSTRUCT PIPELINE
================================================================================

Purpose:     Stack every round into a panel, then build the analysis variables
             once, over all rounds together.
             Once appended the dataset, it builds the variables the pre-analysis 
             plan is written in terms of: transformations, indices, and derived 
             categories.

Inputs:      ${data_clean}/<round>/clean_<round>.dta   (every round)
Outputs:     ${data_final}/panel.dta                   (rounds appended, constructed)
             ${data_final}/analysis_data.dta           (the same, as the analysis input)

Usage:
  Set up the session first, once per Stata session:
      do "scripts/run.do" setup

  do "scripts/01_construct/00_master_construct.do"
  just stata-construct

This pipeline is standalone: given clean round data on disk, it runs without
the cleaning pipeline being run in the same session.

HOW THIS MASTER DIFFERS FROM THE CLEANING MASTER:
  Cleaning modules each load their own data. Construct files do NOT: the first
  construct file (01_construct_panel.do) builds the panel and leaves it in
  memory, any later construct file adds variables to what is already there,
  and the master saves at the end. That is why construct files after the first
  must never `use' or `clear'.

WHY CONSTRUCTION IS NOT DONE PER ROUND:
  Building an index or an outcome separately for each round risks the two
  rounds ending up with different definitions, which would contaminate every
  comparison between them. Appending first and constructing once, both inside
  01_construct_panel.do, removes that possibility structurally.

==============================================================================*/

version 17

// Optional argument: "noappend" skips step 1, which stacks the rounds and
// builds the analysis variables into data/final/panel.dta.
//
// The scons build passes it, because scons builds panel.dta as a target of
// its own. Without this, running the master would re-create panel.dta, Stata
// would stamp the new save time inside it, scons would see the file it just
// checked as changed, and every run would rebuild the whole analysis.
// Running the master by hand passes nothing and appends as usual.
args step_arg

// run.do sets up the session: it finds the project root, moves Stata there,
// defines every path global and loads the shared functions. It is the one file
// that knows how to do that, so run it first and then come back here. Stop
// with a clear message if that has not happened.
if "${ipa_init}" == "" di as error "Session not set up. Run first: do scripts/run.do setup"
assert "${ipa_init}" != ""

capture log close construct
log using "${logs}/construct.log", replace text name(construct)

/*==============================================================================
                            CONTROL SWITCHES
==============================================================================*/

local do_build_panel = 1

// An argument of "noappend" overrides the switch above: the panel is taken as
// it is on disk, already constructed. Anything else is a typo worth stopping
// for.
if "`step_arg'" != "" {
    if "`step_arg'" == "noappend" {
        local do_build_panel = 0
    }
    else {
        di as error "Unknown argument: `step_arg'"
        di as text  "The only argument this file accepts is: noappend"
        exit 198
    }
}

// The construct file that does the work. Appending and construction live in
// one file, so that a variable cannot be defined differently in different
// rounds. Add any further construct file here, after it.
local construct_files "01_construct_panel"

di _n(2) "{hline 70}"
di "CONSTRUCT PIPELINE"
di "{hline 70}"
di "Rounds          : ${rounds}"
di "Build panel     : " cond(`do_build_panel', "YES", "NO (reusing panel.dta)")
di "Construct files : `construct_files'"
di "{hline 70}"

/*==============================================================================
                    STEP 1: BUILD AND CONSTRUCT THE PANEL
==============================================================================*/

// 01_construct_panel.do appends the rounds AND builds the analysis variables,
// saving ${data_final}/panel.dta and leaving the data in memory. Any further
// construct file listed above then adds to what is in memory.

if `do_build_panel' {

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
            di as error "After the first file, construct files must not use"
            di as error "`clear'. See the header of"
            di as error "01_construct/01_construct_panel.do for the rules."
            exit 2000
        }
    }
}
else {
    // Panel taken as it is on disk. Because construction now happens inside
    // 01_construct_panel.do, panel.dta already holds the analysis variables.
    use "${data_final}/panel.dta", clear
}

/*==============================================================================
                    STEP 2: SAVE THE ANALYSIS DATASET
==============================================================================*/

isid ${id} round_num
sort ${id} round_num

verify_keys ${id} round_num, signame("analysis_data")

compress
label data "Analysis panel, constructed `c(current_date)'"
save "${data_final}/analysis_data.dta", replace

di as result "Saved: ${data_final}/analysis_data.dta"

/*==============================================================================
                            DONE
==============================================================================*/

di _n(2) "{hline 70}"
di "CONSTRUCT COMPLETE"
di "Analysis data: ${data_final}/analysis_data.dta"
di "Log          : ${logs}/construct.log"
di "{hline 70}"

log close construct
