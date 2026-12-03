/*==============================================================================
CLEANING MODULE: INCOME
================================================================================

Purpose:     Clean the income section of the survey.

Inputs:      ${data_temp}/${round}/survey.dta   (this section's columns only)
Outputs:     ${data_clean}/${round}/income.dta

Notes:       See 02_demographics.do, in this folder, for the rules
             every cleaning module follows. In short: read ${round}, load only
             your own columns, flag rather than drop, never clear all, never
             open a log, label everything.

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

use ${id} income using "${data_temp}/`r'/survey.dta", clear

isid ${id}

/*==============================================================================
                            CLEAN
==============================================================================*/

capture confirm numeric variable income
if _rc != 0 destring income, replace

// IPA extended missing values: record WHY the value is missing
replace income = .d if income == -98
replace income = .r if income == -99

label variable income "Annual income (local currency)"

// Negative income is not possible in this instrument: flag it, do not fix it
generate byte income_flag_negative = (income < 0) & !missing(income)
label variable income_flag_negative "Flag: negative income reported"

// Flag extreme outliers so the analysis can decide what to do with them.
// Using the 99th percentile rather than a hard-coded cut-off keeps this
// meaningful when the instrument or the currency changes.
quietly summarize income if income >= 0, detail
local p99 = r(p99)
generate byte income_flag_outlier = (income > `p99') & !missing(income)
label variable income_flag_outlier "Flag: income above 99th percentile"

label define yesno 0 "No" 1 "Yes", replace
label values income_flag_negative yesno
label values income_flag_outlier  yesno

/*==============================================================================
                            CHECK AND SAVE
==============================================================================*/

count if income_flag_negative == 1
di as text "Negative income flagged: " r(N)
count if income_flag_outlier == 1
di as text "Outlier income flagged:  " r(N)

verify_keys ${id}, signame("`r'_income")

compress
label data "Income module, `r'"
save "${data_clean}/`r'/income.dta", replace

di as result "Saved: ${data_clean}/`r'/income.dta"
