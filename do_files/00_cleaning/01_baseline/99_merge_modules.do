/*==============================================================================
MERGE CLEANING MODULES
================================================================================

Purpose:     Join this round's module datasets into one clean round dataset.

Inputs:      ${data_clean}/${round}/<module>.dta   (one per module)
Outputs:     ${data_clean}/${round}/clean_${round}.dta

Notes:       - Which modules exist is read from this folder: every NN_<topic>.do
               numbered 02 to 98 is a module, and each is expected to have
               written <topic>.dta. Nothing lists them, so nothing can fall out
               of step with the files.
             - They are merged in filename order, so the lowest-numbered module
               is the master dataset of the merge.
             - The merge asserts a perfect 1:1 match. If a module dropped or
               added observations, this stops with an error, which is the
               intended behaviour: cleaning modules flag, they never drop.
             - Run by 00_master_cleaning.do after all modules for the round.
             - This file belongs to its round folder. Each round has its own
               copy, so a round whose modules merge differently can say so
               here without affecting any other round.

==============================================================================*/

version 17

// Optional argument: which survey round to process.
//
// 00_master_cleaning.do sets ${round} and passes nothing, so running the
// pipeline normally is unaffected. The scons build runs this file directly
// and passes the round here instead.
args round_arg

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
    exit 601
}
do "`ipa_p'/do_files/_init.do" "`ipa_p'"

// _init.do works out ${round} from the round folders, so a round given as an
// argument has to be applied after it has run, not before.
if "`round_arg'" != "" global round "`round_arg'"
/*----------------------------------------------------------------------------*/

local r "${round}"

// The modules are the NN_<topic>.do files sitting beside this one, in
// filename order. round_scan reads them; see do_files/functions.do.
round_scan "`r'"
local folder "`r(folder)'"
local mods   "`r(modules)'"

if "`mods'" == "" {
    di as error "No topic modules found in do_files/00_cleaning/`folder'/"
    exit 601
}

di _n(2) "{hline 70}"
di "MERGING MODULES FOR ROUND: `r'"
di "Folder : do_files/00_cleaning/`folder'"
di "Modules: `mods'"
di "{hline 70}"

/*==============================================================================
                    EVERY MODULE MUST HAVE PRODUCED ITS FILE
================================================================================
  A module whose .dta is missing means it did not run, or it saved under a
  name that does not match its filename. Either way the merge below would
  either fail obscurely or quietly pick up a stale file from an earlier run.
==============================================================================*/

foreach m of local mods {
    capture confirm file "${data_clean}/`r'/`m'.dta"
    if _rc != 0 {
        di as error "Module `m' did not produce ${data_clean}/`r'/`m'.dta"
        di as text  "A module NN_`m'.do must save `m'.dta: the file name and"
        di as text  "the dataset name have to match."
        exit 601
    }
}

/*==============================================================================
                    AND NOTHING ELSE MAY BE SITTING THERE
================================================================================
  A .dta with no module behind it is left over from a module that was deleted
  or renamed. Merging it would silently reinstate variables that were removed
  on purpose, so stop instead.
==============================================================================*/

local present : dir "${data_clean}/`r'" files "*.dta", respectcase
foreach f of local present {
    local stem = substr("`f'", 1, length("`f'") - 4)
    if "`stem'" == "clean_`r'" continue
    if !`: list stem in mods' {
        di as error "${data_clean}/`r'/`f' has no module behind it."
        di as text  "Modules in this round: `mods'"
        di as text  "Delete the stale file, or restore the do-file that made it."
        exit 459
    }
}

/*==============================================================================
                            MERGE
==============================================================================*/

local first : word 1 of `mods'
local rest  : list mods - first

use "${data_clean}/`r'/`first'.dta", clear
di as text "Base module: `first' (`=_N' observations)"

foreach m of local rest {

    // assert(match) fails loudly if the observation sets differ. Do not
    // weaken this to keep(master): a module that silently lost observations
    // is a bug you want to hear about now, not in the analysis.
    merge 1:1 ${id} using "${data_clean}/`r'/`m'.dta", ///
        assert(match) nogenerate

    di as text "Merged module: `m' (`=_N' observations)"
}

/*==============================================================================
                            CHECK AND SAVE
==============================================================================*/

isid ${id}
sort ${id}

// A round-level summary of everything the modules flagged
di _n "FLAGS RAISED DURING CLEANING:"
foreach v of varlist *_flag_* {
    quietly count if `v' == 1
    di as text "  `v': " r(N)
}

verify_keys ${id}, signame("`r'_clean")

compress
label data "Clean `r' data, all modules merged"
save "${data_clean}/`r'/clean_`r'.dta", replace

di as result "Saved: ${data_clean}/`r'/clean_`r'.dta"
