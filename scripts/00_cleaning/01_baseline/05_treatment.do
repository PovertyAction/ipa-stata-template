/*==============================================================================
CLEANING MODULE: TREATMENT ASSIGNMENT
================================================================================

Purpose:     Clean and label the treatment assignment, so that every analysis
             file has ${treatment} available on the analysis dataset.

Inputs:      ${data_temp}/${round}/survey.dta   (this section's columns only)
Outputs:     ${data_clean}/${round}/treatment.dta

Notes:       In this template the assignment arrives as a column of the survey
             export, because the demo data is a single fictitious file. A real
             project almost never works that way: assignment is decided before
             the survey and lives in its own randomisation file. To follow
             that pattern, replace the `use' below with an `import delimited'
             of the assignment file and merge it on ${id}. Everything after
             that line stays as it is.

==============================================================================*/

version 17

// Optional argument: which survey round to process.
//
// 00_master_cleaning.do sets ${round} and passes nothing, so running the
// pipeline normally is unaffected. The scons build runs this file directly
// and passes the round here instead.
args round_arg

// This file is run through run.do (just stata-script <path>) or its master,
// which set up the session. Stop with a clear message if that has not happened.
if "${ipa_init}" == "" di as error "Session not set up. Run this file with run.do"
assert "${ipa_init}" != ""

// A round given as an argument (scons passes one) overrides the default.
if "`round_arg'" != "" global round "`round_arg'"

local r "${round}"

/*==============================================================================
                            LOAD THIS SECTION ONLY
==============================================================================*/

use ${id} treatment using "${data_temp}/`r'/survey.dta", clear

isid ${id}

/*==============================================================================
                            CLEAN
==============================================================================*/

capture confirm numeric variable treatment
if _rc != 0 destring treatment, replace

// Unlike a survey answer, an assignment is never "don't know" or "refused":
// every unit in the randomisation has an arm. Anything else is a merge that
// went wrong upstream, so stop here rather than carry a missing arm into the
// analysis sample.
assert inlist(treatment, 0, 1)

label define treatarm 0 "Control" 1 "Treatment", replace
label values treatment treatarm
label variable treatment "Assigned to treatment"

/*==============================================================================
                            CHECK AND SAVE
==============================================================================*/

// Report the split, so it shows up in the master's log and an assignment that
// is wildly off the intended share is visible straight away.
quietly count if treatment == 1
local n_treat = r(N)
di as text "Assigned to treatment: `n_treat' of `=_N' (" ///
    %4.1f `=100 * `n_treat' / _N' "%)"

verify_keys ${id}, signame("`r'_treatment")

compress
label data "Treatment assignment module, `r'"
save "${data_clean}/`r'/treatment.dta", replace

di as result "Saved: ${data_clean}/`r'/treatment.dta"
