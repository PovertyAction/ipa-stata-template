/*==============================================================================
APPEND ROUNDS INTO A PANEL
================================================================================

Purpose:     Stack every round's clean dataset into one panel, then build the
             analysis variables once, over all rounds at once. Appending and
             construction live in the same file so the two cannot drift apart.

Inputs:      ${data_clean}/<round>/clean_<round>.dta   (every round)
Outputs:     ${data_final}/analysis_data.dta

             This is the construct stage's ONE output: the rounds stacked and
             the analysis variables built, in a single dataset. There is no
             separate intermediate panel file to keep in step with it.
             The data is also left in memory for anything run after this.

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
             - Construction of the analysis variables is done over every round 
               at the same time, so a variable cannot be defined differently 
               in different rounds.
             - Definitions here follow the pre-analysis plan. When the PAP is
               revised, this is the file that changes.
             - Failures here must be loud. Do not wrap construction in a bare
               `capture' block: a silently missing outcome variable is far
               worse than an error message.

==============================================================================*/

version 17

// This file is run through run.do (just stata-script <path>) or its master,
// which set up the session. Stop with a clear message if that has not happened.
if "${ipa_init}" == "" di as error "Session not set up. Run this file with run.do"
assert "${ipa_init}" != ""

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
        di as text  `"    do "scripts/00_cleaning/00_master_cleaning.do" `r'"'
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

// A numeric round is what xt- commands and fixed effects need.
//
// Deliberately NOT encode: encode numbers the values alphabetically, so
// baseline/midline/endline would come out baseline=1, endline=2, midline=3.
// Round fixed effects (${fe} is i.round_num), xtset, and every lag and lead
// would then use the wrong time order, silently. Number the rounds by their
// position in ${rounds} instead, which globals.do builds in folder order --
// that is what the NN_ prefix on each round folder is for.
capture label drop roundlbl
generate byte round_num = .
local k 0
foreach r of global rounds {
    local ++k
    quietly replace round_num = `k' if round == "`r'"
    label define roundlbl `k' "`r'", add
}
label values round_num roundlbl
label variable round_num "Survey round (numeric)"

// Every observation must belong to a known round. A failure here means a round
// was appended that globals.do did not discover.
assert !missing(round_num)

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

// Record a signature of the key, so a later run that silently changes the unit
// of observation is caught rather than quietly producing different results.
verify_keys ${id} round_num, signame("analysis_data")

compress
label data "Analysis panel, constructed `c(current_date)'"
save "${data_final}/analysis_data.dta", replace

di as result "Saved: ${data_final}/analysis_data.dta"
