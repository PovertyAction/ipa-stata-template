/*==============================================================================
CLEANING MODULE: EDUCATION
================================================================================

Purpose:     Clean the education section of the survey.

Inputs:      ${data_temp}/${round}/survey.dta   (this section's columns only)
Outputs:     ${data_clean}/${round}/education.dta

Notes:       See 02_demographics.do, in this folder, for the rules
             every cleaning module follows.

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

use ${id} education using "${data_temp}/`r'/survey.dta", clear

isid ${id}

/*==============================================================================
                            CLEAN
==============================================================================*/

capture confirm numeric variable education
if _rc != 0 destring education, replace

// IPA extended missing values: record WHY the value is missing
replace education = .d if education == -98
replace education = .r if education == -99

label variable education "Years of education completed"

generate byte educ_flag_implausible = (education < 0 | education > 25) ///
    & !missing(education)
label variable educ_flag_implausible "Flag: education outside plausible range (0-25)"

label define yesno 0 "No" 1 "Yes", replace
label values educ_flag_implausible yesno

// A categorical version is useful for descriptive tables. This is a direct
// recode of a cleaned variable, so it belongs here rather than in construct;
// anything that combines sections or feeds a pre-analysis-plan outcome goes
// in 01_construct/ instead.
generate byte educ_level = .
replace educ_level = 1 if education <= 8  & !missing(education)
replace educ_level = 2 if education > 8   & education <= 12
replace educ_level = 3 if education > 12  & education <= 16
replace educ_level = 4 if education > 16  & !missing(education)

label define educ_lbl 1 "Primary or less" 2 "Secondary" 3 "Tertiary" 4 "Postgraduate", replace
label values educ_level educ_lbl
label variable educ_level "Education level (categorical)"

/*==============================================================================
                            CHECK AND SAVE
==============================================================================*/

count if educ_flag_implausible == 1
di as text "Implausible education values flagged: " r(N)

verify_keys ${id}, signame("`r'_education")

compress
label data "Education module, `r'"
save "${data_clean}/`r'/education.dta", replace

di as result "Saved: ${data_clean}/`r'/education.dta"
