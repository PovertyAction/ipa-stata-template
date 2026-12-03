/*==============================================================================
CONSTRUCT ANALYSIS VARIABLES
================================================================================

Purpose:     Build the variables the pre-analysis plan is written in terms of:
             transformations, indices, and derived categories.

Inputs:      the panel, ALREADY IN MEMORY (loaded by 00_master_construct.do)
Outputs:     none directly; adds variables to the data in memory

IMPORTANT, and different from a cleaning module:
  Construct files work on the dataset already in memory. Do NOT `use' and do
  NOT `clear' in this file. The master loads the panel once, runs each
  construct file in turn, and saves at the end. A stray `clear' here silently
  empties the chain and you end up with an empty analysis dataset.

Notes:       - This runs ONCE, over every round at the same time, so a variable
               cannot be defined differently in different rounds.
             - Definitions here follow the pre-analysis plan. When the PAP is
               revised, this is the file that changes.
             - Failures here must be loud. Do not wrap construction in a bare
               `capture' block: a silently missing outcome variable is far
               worse than an error message.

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

// This file expects data in memory, so check that before doing anything
if _N == 0 {
    di as error "No data in memory."
    di as error "02b_construct_vars.do is run by 00_master_construct.do, which"
    di as error "loads the panel first. Run that instead of this file alone."
    exit 2000
}
confirm variable ${id}

di _n(2) "{hline 70}"
di "CONSTRUCTING ANALYSIS VARIABLES"
di "Observations in memory: `=_N'"
di "{hline 70}"

/*==============================================================================
                            TRANSFORMATIONS
==============================================================================*/

// Log income. Income can legitimately be zero, so use log(1 + x) rather than
// log(x), which would silently turn every zero into a missing value.
generate double log_income = ln(1 + income) if income >= 0 & !missing(income)
label variable log_income "Log(1 + annual income)"

// Standardised (z-score) versions, for effect sizes in standard deviations.
// Standardising over the POOLED panel is deliberate: it gives one common
// scale, so a one-SD change means the same thing in every round.
foreach var of varlist age income education {
    egen double `var'_z = std(`var')
    label variable `var'_z "`var' (standardised, pooled across rounds)"
}

// Quadratic term for age
generate double age_squared = age^2
label variable age_squared "Age squared"

/*==============================================================================
                            DERIVED CATEGORIES
==============================================================================*/

// Income quintiles, computed within round so that the quintile means
// "position in this round's distribution" rather than being driven by
// whichever round happened to be richer.
generate byte income_quintile = .
levelsof round_num, local(rlevels)
foreach rl of local rlevels {
    quietly xtile _q = income if round_num == `rl' & income >= 0, nq(5)
    quietly replace income_quintile = _q if round_num == `rl'
    drop _q
}
label variable income_quintile "Income quintile (1 = lowest, within round)"

/*==============================================================================
                            INTERACTIONS
==============================================================================*/

generate double female_x_age = female * age
label variable female_x_age "Female x age"

generate double female_x_educ = female * education
label variable female_x_educ "Female x years of education"

/*==============================================================================
                            ANALYSIS SAMPLE
==============================================================================*/

// One explicit flag defining who is in the main analysis. Every analysis file
// restricts on this, so the sample is defined once, here, and not reinvented
// table by table.
generate byte analysis_sample = 1
label variable analysis_sample "1 if included in the main analysis sample"

// Restriction 1: working-age adults
replace analysis_sample = 0 if age < 18 | age > 80

// Restriction 2: the outcome must exist
replace analysis_sample = 0 if missing(log_income)

// Restriction 3: exclude values the cleaning stage flagged as impossible
replace analysis_sample = 0 if income_flag_negative == 1
replace analysis_sample = 0 if age_flag_implausible == 1
replace analysis_sample = 0 if educ_flag_implausible == 1

label define yesno 0 "No" 1 "Yes", replace
label values analysis_sample yesno

// Report the restrictions, so the log says exactly how the sample was built
quietly count
local total = r(N)
quietly count if analysis_sample == 1
local kept = r(N)
di _n "ANALYSIS SAMPLE:"
di as text "  Total observations : `total'"
di as text "  In analysis sample : `kept'"
di as text "  Excluded           : `=`total' - `kept''"

// The sample must not be empty, and should not be mostly empty: either means
// a restriction above is wrong.
assert `kept' > 0
if `kept' < `total' / 2 {
    di as error "WARNING: more than half of observations excluded. Check the restrictions."
}

di _n as result "Constructed `=c(k)' variables in total."
