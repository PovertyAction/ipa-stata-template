/*==============================================================================
APPEND ROUNDS INTO A PANEL
================================================================================

Purpose:     Stack every round's clean dataset into one panel, so that the
             construct step can build variables once, over all rounds at once.

Inputs:      ${data_clean}/<round>/clean_<round>.dta   (every round)
Outputs:     ${data_final}/panel.dta

Why this matters:
  Variables are constructed AFTER this append, never before. If an index or an
  outcome were built separately for each round, the two rounds could end up
  with subtly different definitions, and the difference between rounds would
  then mix real change with definition drift. Building them once, over the
  stacked data, makes that impossible rather than merely discouraged.

Notes:       - Run by 00_master_construct.do.
             - Appending is where cross-round inconsistencies surface: a
               variable stored as string in one round and numeric in another
               stops here. That is the right place to find out.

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
    exit 601
}
do "`ipa_p'/do_files/_init.do" "`ipa_p'"
/*----------------------------------------------------------------------------*/

local round_list "${rounds}"
local first : word 1 of `round_list'
local rest  : list round_list - first

di _n(2) "{hline 70}"
di "BUILDING PANEL FROM ROUNDS: `round_list'"
di "{hline 70}"

/*==============================================================================
                            CHECK INPUTS EXIST
==============================================================================*/

// Fail with a useful message rather than a bare file-not-found halfway through
foreach r of local round_list {
    capture confirm file "${data_clean}/`r'/clean_`r'.dta"
    if _rc != 0 {
        di as error "Missing clean data for round `r'."
        di as error "Expected: ${data_clean}/`r'/clean_`r'.dta"
        di as text  "Run the cleaning pipeline first:"
        di as text  `"    do "do_files/00_cleaning/00_master_cleaning.do" `r'"'
        exit 601
    }
}

/*==============================================================================
                            APPEND
==============================================================================*/

use "${data_clean}/`first'/clean_`first'.dta", clear
generate str32 round = "`first'"
di as text "Base round: `first' (`=_N' observations)"

foreach r of local rest {
    append using "${data_clean}/`r'/clean_`r'.dta"
    replace round = "`r'" if round == ""
    di as text "Appended round: `r' (total now `=_N' observations)"
}

label variable round "Survey round"

// A numeric round is what xt- commands and fixed effects need
encode round, generate(round_num)
label variable round_num "Survey round (numeric)"

/*==============================================================================
                            CHECK AND SAVE
==============================================================================*/

// One observation per unit per round. This is the panel's defining property,
// and it is also what catches an ID that was reused across rounds by mistake.
isid ${id} round_num

// Report panel structure: an unbalanced panel is normal (attrition), but you
// should always know how unbalanced it is.
di _n "PANEL STRUCTURE:"
tabulate round, missing

quietly levelsof round_num, local(nrounds)
local n_rounds : word count `nrounds'
if `n_rounds' > 1 {
    quietly by ${id}, sort: generate byte _nrounds = _N
    quietly count if _nrounds == `n_rounds'
    di as text "Units observed in all `n_rounds' rounds: " r(N)
    drop _nrounds
}

sort ${id} round_num
compress
label data "Panel: all rounds appended, before construction"
save "${data_final}/panel.dta", replace

di as result "Saved: ${data_final}/panel.dta"
