/*==============================================================================
CLEANING MODULE: DEMOGRAPHICS
================================================================================

Purpose:     Clean the demographics section (age, gender) of the survey.

Inputs:      ${data_temp}/${round}/survey.dta   (this section's columns only)
Outputs:     ${data_clean}/${round}/demographics.dta

Notes:       WHERE THIS FILE LIVES AND WHY IT IS NAMED THIS WAY:
             - It belongs to its round folder, 01_baseline/. Everything that
               cleans the baseline round lives there, and nothing else does.
             - The number sets the order it runs in, between 01 (the import)
               and 99 (the merge). Number topic modules 02 to 98.
             - The name after the number is the dataset it must save:
               02_demographics.do saves demographics.dta. The merge step
               checks this, so the two cannot drift apart.
             - When a later round asks these questions differently, copy the
               whole folder and edit the copy. Each round is self-contained.

             Rules that every cleaning module follows:
             - Read ${round}; never set it. The master owns it.
             - Load only this section's columns, plus the ID.
             - Never `clear all': it would drop the globals the master set.
               Use `use ..., clear' instead.
             - Never drop observations. Flag them instead: 99_merge_modules.do
               requires every module to carry exactly the same set of IDs.
             - Never open a log. The master's log is already recording this.
             - Label every variable you create or change.
             - Cross-section logic (combining this section with another) does
               NOT belong here, because a module only sees its own columns.
               Put it in 01_construct/.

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

/*==============================================================================
                            LOAD THIS SECTION ONLY
==============================================================================*/

use ${id} age gender using "${data_temp}/`r'/survey.dta", clear

isid ${id}

/*==============================================================================
                            CLEAN
==============================================================================*/

// --- age ---------------------------------------------------------------------
// IPA extended missing values record WHY a value is missing:
//   .d = don't know   .r = refused   .n = not applicable   .s = skipped
// Replace the survey's numeric codes with the matching extended missing value.
capture confirm numeric variable age
if _rc != 0 destring age, replace

replace age = .d if age == -98
replace age = .r if age == -99

label variable age "Age in years"

// Flag implausible values rather than dropping or overwriting them: the
// decision to exclude belongs to the analysis sample, not to cleaning.
generate byte age_flag_implausible = (age < 0 | age > 110) & !missing(age)
label variable age_flag_implausible "Flag: age outside plausible range (0-110)"

// --- gender -------------------------------------------------------------------
// The raw export stores gender as text. Encode it to a labelled numeric, which
// is what every later command expects.
capture confirm string variable gender
if _rc == 0 {
    replace gender = strtrim(gender)
    generate byte female = .
    replace female = 1 if lower(gender) == "female"
    replace female = 0 if lower(gender) == "male"
}
else {
    generate byte female = (gender == 2) if !missing(gender)
}

label define yesno 0 "No" 1 "Yes", replace
label values female yesno
label variable female "Respondent is female"

drop gender

/*==============================================================================
                            CHECK AND SAVE
==============================================================================*/

// Report what we flagged, so it shows up in the master's log
count if age_flag_implausible == 1
di as text "Implausible ages flagged: " r(N)

verify_keys ${id}, signame("`r'_demographics")

compress
label data "Demographics module, `r'"
save "${data_clean}/`r'/demographics.dta", replace

di as result "Saved: ${data_clean}/`r'/demographics.dta"
