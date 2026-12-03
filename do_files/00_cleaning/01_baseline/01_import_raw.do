/*==============================================================================
IMPORT RAW SURVEY DATA
================================================================================

Purpose:     Convert one round's wide raw export to Stata format, once, so that
             every cleaning module can load just its own columns from it.

Inputs:      ${data_raw}/${round}/survey.csv
Outputs:     ${data_temp}/${round}/survey.dta

Why this step exists:
  Cleaning modules each read only their own section of the instrument, using
      use id ls_* using "survey.dta", clear
  That form of `use' only works on a .dta file: `import delimited' has no way
  to keep a named subset of columns, and it would load the whole wide file into
  memory every time. Converting once per round keeps every module cheap and
  keeps a very wide instrument within Stata's variable limit.

Notes:       - It belongs to its round folder, and every round folder has its
               own copy. Number 01 is what makes it run before the modules;
               the master does not treat it specially.
             - That copy is the point: raw exports differ between rounds far
               more often than cleaning logic does -- a different file name,
               a different column case, a different encoding. Change this
               round's copy without touching any other round.
             - Run by 00_master_cleaning.do, once per round, before the modules.
             - ${round} is set by the master. Do not set it here.
             - The output is an intermediate file: data/temp/ is gitignored.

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
    Finds the project and runs do_files/_init.do, which defines every global
    path. _init.do returns immediately if the session is already set up.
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

// _init.do works out ${round} from the round folders, so a round given as an
// argument has to be applied after it has run, not before.
if "`round_arg'" != "" global round "`round_arg'"
/*----------------------------------------------------------------------------*/

local r "${round}"

di _n(2) "{hline 70}"
di "IMPORTING RAW DATA: round `r'"
di "{hline 70}"

/*==============================================================================
                            IMPORT
==============================================================================*/

// case(lower) matters: the raw export uses ID, Age, Gender; every module and
// every later script expects lowercase names.
import delimited "${data_raw}/`r'/survey.csv", clear varnames(1) case(lower) ///
    bindquote(strict) stripquote(yes)

// Check the import produced something usable before anything downstream runs
assert _N > 0
confirm variable ${id}

// The identifier must be unique and non-missing: every module merges on it.
// Using the sample file with duplicate IDs will stop here, on purpose.
isid ${id}

di as result "Imported `=c(k)' variables, `=_N' observations."

/*==============================================================================
                            SAVE
==============================================================================*/

compress
label data "Raw `r' survey, imported `c(current_date)'"
save "${data_temp}/`r'/survey.dta", replace

di as result "Saved: ${data_temp}/`r'/survey.dta"
