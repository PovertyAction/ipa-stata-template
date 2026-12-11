/*==============================================================================
ROBUSTNESS CHECKS
================================================================================

Purpose:     Show that the main results do not depend on particular choices of
             specification, sample, or estimator.

Inputs:      ${data_final}/analysis_data.dta
Outputs:     ${tables}/${tab_robustness}_specification.tex
             ${tables}/${tab_robustness}_sample.tex

Notes:       Each check varies ONE thing against the main specification in
             _specs.do, so that a difference in the estimate can be attributed
             to that one change.

==============================================================================*/

version 17

// This file is run through run.do (just stata-script <path>) or its master,
// which set up the session. Stop with a clear message if that has not happened.
if "${ipa_init}" == "" di as error "Session not set up. Run this file with run.do"
assert "${ipa_init}" != ""

// Analysis specifications (treatment, controls, outcome families)
do "${analysis}/_specs.do"

di _n(2) "{hline 70}"
di "ROBUSTNESS CHECKS"
di "{hline 70}"

use "${data_final}/analysis_data.dta", clear
keep ${sample_if}

// The primary outcome: the first outcome of the first family
local firstfam : word 1 of ${families}
local y : word 1 of ${fam_`firstfam'}
di as text "Primary outcome for robustness: `y'"

/*==============================================================================
                    VARYING THE SPECIFICATION
==============================================================================*/

estimates clear

// (1) Main specification, for reference
eststo r_main: quietly regress `y' ${treatment} ${controls} ${fe}, ///
    vce(cluster ${cluster})
estadd local desc "Main"

// (2) No controls
eststo r_nocon: quietly regress `y' ${treatment} ${fe}, ///
    vce(cluster ${cluster})
estadd local desc "No controls"

// (3) Robust rather than clustered standard errors
eststo r_robust: quietly regress `y' ${treatment} ${controls} ${fe}, robust
estadd local desc "Robust SE"

// (4) Median rather than mean effects, which are less sensitive to outliers.
//
// Unlike columns 1-3 this changes more than one thing: qreg takes neither the
// round fixed effects in ${fe} nor vce(cluster), so this column is a different
// estimator WITHOUT fixed effects and WITHOUT clustered standard errors. Read
// it as a check on outlier sensitivity, not as a like-for-like comparison.
capture {
    eststo r_qreg: quietly qreg `y' ${treatment} ${controls}
    estadd local desc "Median"
}
if _rc != 0 di as error "  quantile regression failed; skipping that column"

esttab r_* using "${tables}/${tab_robustness}_specification.tex", ///
    replace ///
    ${tab_format} ///
    star(${star_levels}) ///
    keep(${treatment}) ///
    scalars("desc Specification" "N Observations") ///
    title("Robustness: alternative specifications") ///
    nomtitles ///
    note("Outcome: `y'. Columns 1-3 each change one element of the main specification. The Median column is a different estimator (qreg) and drops both the round fixed effects and the clustered standard errors, which it does not support.")

di as result "Table exported: ${tables}/${tab_robustness}_specification.tex"

/*==============================================================================
                    VARYING THE SAMPLE
==============================================================================*/

estimates clear

// (1) Full analysis sample
eststo s_full: quietly regress `y' ${treatment} ${controls} ${fe}, ///
    vce(cluster ${cluster})
estadd local desc "Full sample"

// (2) Excluding flagged outliers
eststo s_nooutlier: quietly regress `y' ${treatment} ${controls} ${fe} ///
    if income_flag_outlier == 0, vce(cluster ${cluster})
estadd local desc "No outliers"

// (3) Women only
eststo s_female: quietly regress `y' ${treatment} ${controls} ${fe} ///
    if female == 1, vce(cluster ${cluster})
estadd local desc "Women"

// (4) Men only
eststo s_male: quietly regress `y' ${treatment} ${controls} ${fe} ///
    if female == 0, vce(cluster ${cluster})
estadd local desc "Men"

esttab s_* using "${tables}/${tab_robustness}_sample.tex", ///
    replace ///
    ${tab_format} ///
    star(${star_levels}) ///
    keep(${treatment}) ///
    scalars("desc Sample" "N Observations") ///
    title("Robustness: alternative samples") ///
    nomtitles ///
    note("Outcome: `y'. Subgroup results are exploratory unless the pre-analysis plan specified them.")

di as result "Table exported: ${tables}/${tab_robustness}_sample.tex"

estimates clear

di _n "{hline 70}"
di "NOTE: subgroup splits above are EXPLORATORY unless pre-specified."
di "Report them as such, separately from pre-specified results."
di "{hline 70}"
