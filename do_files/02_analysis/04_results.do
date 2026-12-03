/*==============================================================================
MAIN RESULTS
================================================================================

Purpose:     Estimate the pre-specified treatment effects, one table per
             outcome family from the pre-analysis plan.

Inputs:      ${data_final}/analysis_data.dta
Outputs:     ${tables}/${tab_main}_<family>.tex   (one per outcome family)

Specification:
  Everything estimated here comes from _specs.do: the treatment variable, the
  controls, the fixed effects, the clustering, and which outcomes belong to
  which family. Nothing in this file invents a variable list of its own, so a
  revision to the pre-analysis plan is a change to _specs.do and not here.

  For each outcome, two specifications are reported:
    (1) treatment alone, plus round fixed effects
    (2) treatment plus the pre-specified controls

Notes:       NOTE ON THE SAMPLE DATA: the template's treatment assignment is a
             random placeholder (see 01_construct/02a_construct_treatment.do), so
             the estimates produced here are null by construction. They
             demonstrate the machinery; they are not results.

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
do "`ipa_p'/do_files/02_analysis/_specs.do"
/*----------------------------------------------------------------------------*/

di _n(2) "{hline 70}"
di "MAIN RESULTS"
di "{hline 70}"

use "${data_final}/analysis_data.dta", clear
keep ${sample_if}

di as text "Analysis sample: `=_N' observations"
di as text "Outcome families: ${families}"

/*==============================================================================
                    ONE TABLE PER OUTCOME FAMILY
==============================================================================*/

foreach fam of global families {

    local outcomes "${fam_`fam'}"
    local famname  "${famname_`fam'}"

    di _n "{hline 70}"
    di "FAMILY: `famname'   (outcomes: `outcomes')"
    di "{hline 70}"

    estimates clear
    local mtitles ""

    foreach y of local outcomes {

        // Skip an outcome that does not exist rather than failing the whole
        // table: a PAP often lists outcomes collected in only some rounds.
        capture confirm variable `y'
        if _rc != 0 {
            di as error "  outcome `y' not found; skipping"
            continue
        }

        // (1) Treatment only, with round fixed effects
        eststo `y'_1: quietly regress `y' ${treatment} ${fe}, ///
            vce(cluster ${cluster})
        estadd local hascontrols "No"
        estadd local hasfe       "Yes"

        // (2) Treatment plus pre-specified controls
        eststo `y'_2: quietly regress `y' ${treatment} ${controls} ${fe}, ///
            vce(cluster ${cluster})
        estadd local hascontrols "Yes"
        estadd local hasfe       "Yes"

        local mtitles `"`mtitles' "`y'" "`y'""'

        di as text "  estimated: `y'"
    }

    /*--------------------------------------------------------------------------
                            EXPORT THE FAMILY TABLE
    --------------------------------------------------------------------------*/

    esttab * using "${tables}/${tab_main}_`fam'.tex", ///
        replace ///
        ${tab_format} ///
        star(${star_levels}) ///
        keep(${treatment}) ///
        scalars("hascontrols Controls" "hasfe Round FE" "N Observations") ///
        title("Treatment effects: `famname'") ///
        mtitles(`mtitles') ///
        note("Standard errors clustered on ${cluster}. Odd columns: treatment and round fixed effects only. Even columns: adds pre-specified controls.")

    di as result "Table exported: ${tables}/${tab_main}_`fam'.tex"

    estimates clear
}

/*==============================================================================
                    MULTIPLE HYPOTHESIS TESTING
==============================================================================*/

// With several outcomes in a family, some will be significant by chance.
// A pre-analysis plan that specifies families usually also specifies a
// correction within each family.
//
// This is left as an explicit decision rather than applied silently, because
// which correction to use is a PAP question, not a coding one. Two common
// choices, neither currently in .config/stata/stata_requirements.txt:
//
//   wyoung  - Westfall-Young step-down, resampling based
//             ssc install wyoung
//   rwolf   - Romano-Wolf step-down
//             ssc install rwolf
//
// Example, once installed:
//
//   wyoung ${fam_income}, cmd(regress OUTCOMEVAR ${treatment} ${controls} ${fe}, ///
//       vce(cluster ${cluster})) familyp(${treatment}) bootstraps(1000) seed(${seed})

di _n "{hline 70}"
di "NOTE: no multiple-hypothesis correction has been applied."
di "See the end of 02_analysis/04_results.do for how to add one."
di "{hline 70}"
