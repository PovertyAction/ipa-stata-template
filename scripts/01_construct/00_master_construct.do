/*==============================================================================
MASTER: CONSTRUCT PIPELINE
================================================================================

Purpose:     Stack every round into a panel, then build the analysis variables
             once, over all rounds together.
             Once appended the dataset, it builds the variables the pre-analysis 
             plan is written in terms of: transformations, indices, and derived 
             categories.

Inputs:      ${data_clean}/<round>/clean_<round>.dta   (every round)
Outputs:     ${data_final}/analysis_data.dta           (rounds appended, constructed)

Usage:
  Set up the session first, once per Stata session:
      do "scripts/run.do" setup

  do "scripts/01_construct/00_master_construct.do"
  just stata-construct

This pipeline is standalone: given clean round data on disk, it runs without
the cleaning pipeline being run in the same session.

HOW THIS MASTER DIFFERS FROM THE CLEANING MASTER:
  Cleaning modules each load their own data and each save their own file.
  Construct files do NOT: 01_construct_panel.do stacks the rounds, builds the
  analysis variables, saves the one analysis dataset and leaves it in memory.
  Any later construct file adds variables to what is already there, so a
  construct file after the first must never `use' or `clear'.

  THE CONSTRUCT STAGE HAS ONE OUTPUT: analysis_data.dta. There is deliberately
  no separate intermediate panel file, because two datasets holding the same
  rows invite the question of which one an analysis actually read.

  IF YOU ADD A SECOND CONSTRUCT FILE: it must save analysis_data.dta itself at
  the end, the same way 01_construct_panel.do does. This master does not save,
  so a file that only builds variables in memory would lose them.

WHY CONSTRUCTION IS NOT DONE PER ROUND:
  Building an index or an outcome separately for each round risks the two
  rounds ending up with different definitions, which would contaminate every
  comparison between them. Appending first and constructing once, both inside
  01_construct_panel.do, removes that possibility structurally.

==============================================================================*/

version 17

// This master takes no arguments. (It used to accept "noappend", which skipped
// the append and reused an intermediate panel.dta. That file no longer exists:
// the construct stage produces one dataset, and scons builds this stage as a
// single node, so there is nothing left for the argument to do.)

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

// The construct file that does the work. Appending and construction live in
// one file, so that a variable cannot be defined differently in different
// rounds. Add any further construct file here, after it.
local construct_files "01_construct_panel"

di _n(2) "{hline 70}"
di "CONSTRUCT PIPELINE"
di "{hline 70}"
di "Rounds          : ${rounds}"
di "Construct files : `construct_files'"
di "{hline 70}"

/*==============================================================================
                    RUN THE CONSTRUCT FILES
==============================================================================*/

// 01_construct_panel.do appends the rounds, builds the analysis variables,
// saves ${data_final}/analysis_data.dta and leaves it in memory. Any further
// construct file listed above then adds to what is in memory, and must save
// analysis_data.dta again itself.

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

/*==============================================================================
                            CHECK THE OUTPUT
==============================================================================*/

// The construct files save; this master only confirms the result is there and
// is what the analysis stage expects. A missing file here means a construct
// file built variables in memory and never wrote them out.
capture confirm file "${data_final}/analysis_data.dta"
if _rc != 0 {
    di as error "No analysis dataset at ${data_final}/analysis_data.dta."
    di as error "The last construct file must save it. See the header of"
    di as error "01_construct/01_construct_panel.do."
    exit 601
}

isid ${id} round_num

/*==============================================================================
                            DONE
==============================================================================*/

di _n(2) "{hline 70}"
di "CONSTRUCT COMPLETE"
di "Analysis data: ${data_final}/analysis_data.dta"
di "Log          : ${logs}/construct.log"
di "{hline 70}"

log close construct
