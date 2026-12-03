/*==============================================================================
MASTER: CLEANING PIPELINE
================================================================================

Purpose:     Turn each round's raw survey export into one clean round dataset,
             by running that round's own cleaning do-files in order.

Inputs:      ${data_raw}/<round>/survey.csv
Outputs:     ${data_temp}/<round>/survey.dta          (imported raw)
             ${data_clean}/<round>/<topic>.dta        (one per topic module)
             ${data_clean}/<round>/clean_<round>.dta  (the round, merged)

Usage:
  All rounds:   do "do_files/00_cleaning/00_master_cleaning.do"
  One round:    do "do_files/00_cleaning/00_master_cleaning.do" baseline
  Via just:     just stata-clean-data   /   just stata-clean-data baseline

HOW THIS FILE DECIDES WHAT TO RUN:
  It does not decide. The folders do.

      do_files/00_cleaning/01_baseline/        IS the round "baseline"
      do_files/00_cleaning/01_baseline/*.do    ARE its steps, in filename order

  Adding a survey round means creating a folder; adding a cleaning topic means
  creating a file inside one. Nothing lists rounds or topics anywhere, so there
  is no list that can fall out of step with the files on disk.

  A round folder's two-digit prefix sets the survey order and is then stripped:
  01_baseline -> round "baseline" -> data/clean/baseline/.

  Inside a round folder, 01_import_raw.do runs first and 99_merge_modules.do
  runs last because of their numbers, not because this file treats them
  specially. Topic modules are numbered 02 to 98, in between.

ADDING A ROUND:
  1. Copy an existing round folder to the next number, e.g. 02_endline/.
  2. Put that round's export at data/raw/endline/survey.csv.
  3. Edit the copied files for whatever changed in the instrument.
  Nothing else. The next run picks it up.

This pipeline is standalone: it does not need the construct or analysis
pipelines, and nothing here depends on them having run.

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

// Optional argument: a single round to run. Default is every round.
args round_arg

if "`round_arg'" != "" {
    // Check it is a round we know about, so a typo fails here and not later
    if !`: list round_arg in global(rounds)' {
        di as error "Unknown round: `round_arg'"
        di as text  "Round folders under do_files/00_cleaning/ give: ${rounds}"
        exit 198
    }
    local round_list "`round_arg'"
}
else {
    local round_list "${rounds}"
}

/*==============================================================================
                            CONTROL SWITCH
==============================================================================*/

// Importing a wide raw export is the one slow step that is usually unchanged
// while you iterate on the cleaning. Set this to 0 to reuse the .dta already
// in data/temp/ and go straight to the topic modules.
//
// There is deliberately no switch per module. To re-run one module, run that
// one file instead:
//     just stata-script 00_cleaning/01_baseline/03_income
local do_import = 1

di _n(2) "{hline 70}"
di "CLEANING PIPELINE"
di "{hline 70}"
di "Rounds to process : `round_list'"
di "Import raw        : " cond(`do_import', "YES", "NO (reusing data/temp/)")
di "{hline 70}"

/*==============================================================================
                            RUN EACH ROUND
==============================================================================*/

foreach r of local round_list {

    // ${round} is the contract between this master and every file it runs.
    // It must be a global: locals do not pass into a do-file.
    global round "`r'"

    // What is actually in this round's folder, in the order it will run.
    round_scan "`r'"
    local folder  "`r(folder)'"
    local path    "`r(path)'"
    local files   "`r(files)'"
    local modules "`r(modules)'"

    // Both fixed files must be present. Without the import there is nothing
    // to clean; without the merge the round produces no clean_<round>.dta,
    // and the construct pipeline would then quietly build its panel from
    // whichever stale one happened to be left on disk.
    foreach req in 01_import_raw.do 99_merge_modules.do {
        if !`: list req in files' {
            di as error "Missing: do_files/00_cleaning/`folder'/`req'"
            di as text  "Every round folder needs both the import and the merge."
            di as text  "Copy the missing one from another round folder."
            exit 601
        }
    }

    if "`modules'" == "" {
        di as error "No topic modules in do_files/00_cleaning/`folder'/"
        di as text  "A round folder needs at least one NN_<topic>.do file,"
        di as text  "numbered between 02 and 98."
        exit 601
    }

    capture log close cleaning
    log using "${logs}/cleaning_`r'.log", replace text name(cleaning)

    di _n(2) "{hline 70}"
    di "ROUND  : `r'"
    di "FOLDER : do_files/00_cleaning/`folder'"
    di "STEPS  : `files'"
    di "MODULES: `modules'"
    di "{hline 70}"

    foreach f of local files {

        if `do_import' == 0 & "`f'" == "01_import_raw.do" {
            di _n "SKIPPED: `f'   (do_import = 0)"
            continue
        }

        di _n "{hline 70}"
        di "RUNNING: `folder'/`f'"
        di "{hline 70}"

        do "`path'/`f'"
    }

    log close cleaning
}

/*==============================================================================
                            DONE
==============================================================================*/

// Do not leave ${round} set. The construct pipeline works on the pooled panel
// and must never silently inherit a round from whatever ran last.
macro drop round

di _n(2) "{hline 70}"
di "CLEANING COMPLETE for: `round_list'"
di "Clean data: ${data_clean}/<round>/clean_<round>.dta"
di "Logs      : ${logs}/cleaning_<round>.log"
di "{hline 70}"
