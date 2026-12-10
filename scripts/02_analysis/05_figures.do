/*==============================================================================
FIGURES
================================================================================

Purpose:     Produce the figures that accompany the main results.

Inputs:      ${data_final}/analysis_data.dta        (figure 1)
             ${results}/${warehouse}.dta           (figure 2)
Outputs:     ${figures}/fig01_outcome_distribution.pdf
             ${figures}/fig02_treatment_effects.pdf

Notes:       Uses the ipaplots scheme for IPA branding when it is installed,
             falling back to a built-in scheme otherwise, so the pipeline runs
             on a machine without it.

             Figure 1 shows the raw distribution, so it reads the analysis
             data. Figure 2 shows estimates, so it reads the results warehouse
             rather than re-running the regressions: the points it plots are
             the same rows the main tables report.

==============================================================================*/

version 17

// This file is run through run.do (just stata-script <path>) or its master,
// which set up the session. Stop with a clear message if that has not happened.
if "${ipa_init}" == "" di as error "Session not set up. Run this file with run.do"
assert "${ipa_init}" != ""

// Analysis specifications (treatment, controls, outcome families)
do "${analysis}/_specs.do"

di _n(2) "{hline 70}"
di "FIGURES"
di "{hline 70}"

/*==============================================================================
                            GRAPH SCHEME
==============================================================================*/

capture set scheme ipaplots
if _rc != 0 {
    di as text "ipaplots not available; using s2color."
    di as text "IPA staff can install it with: just stata-install-packages"
    set scheme s2color
}
else {
    di as text "Using the ipaplots scheme."
}

use "${data_final}/analysis_data.dta", clear
keep ${sample_if}

local firstfam : word 1 of ${families}
local y : word 1 of ${fam_`firstfam'}

/*==============================================================================
                    FIGURE 1: OUTCOME DISTRIBUTION BY ARM
==============================================================================*/

twoway ///
    (kdensity `y' if ${treatment} == 0) ///
    (kdensity `y' if ${treatment} == 1, lpattern(dash)) ///
    , ///
    title("Distribution of `y' by treatment arm") ///
    xtitle("`y'") ytitle("Density") ///
    legend(order(1 "Control" 2 "Treatment")) ///
    note("Analysis sample. Fictitious demonstration data with a simulated treatment effect.")

graph export "${figures}/fig01_outcome_distribution.pdf", replace
di as result "Figure exported: ${figures}/fig01_outcome_distribution.pdf"

/*==============================================================================
                    FIGURE 2: TREATMENT EFFECTS ACROSS OUTCOMES
==============================================================================*/

// A coefficient plot of the treatment effect on every pre-specified outcome,
// which is usually a clearer summary of a family than the table is.
//
// Every point and interval is read from the results warehouse, so this figure
// and the main tables cannot disagree, and no regression runs twice. It is
// drawn with twoway rather than coefplot for the same reason the tables are
// written directly: coefplot needs stored estimates, and there are none here.

capture confirm file "${results}/${warehouse}.dta"
if _rc != 0 {
    di as error "Missing ${results}/${warehouse}.dta; skipping figure 2."
    di as text  `"Build it first: do "scripts/02_analysis/03_results_warehouse.do""'
}
else {

    use "${results}/${warehouse}.dta", clear
    keep if spec_id == "${spec_main}"

    if _N == 0 {
        di as error "No ${spec_main} rows in the warehouse; skipping figure 2."
    }
    else {

        // Two steps, not ${speclabel_${spec_main}}: Stata does not reliably
        // expand a global whose name is itself built from a global.
        local sm "${spec_main}"
        local mainlab "${speclabel_`sm'}"

        sort outcome_family outcome
        quietly generate int outcome_num = _n

        // Axis labels: the outcome labels, trimmed so a long one does not
        // crowd the plot.
        local labcmd ""
        forvalues i = 1/`=_N' {
            local lab = substr(outcome_label[`i'], 1, 28)
            local labcmd `"`labcmd' `i' "`lab'""'
        }
        capture label drop outcomelbl
        label define outcomelbl `labcmd'
        label values outcome_num outcomelbl

        twoway ///
            (rcap ci_ub ci_lb outcome_num) ///
            (scatter estimate outcome_num) ///
            , ///
            yline(0, lpattern(dash)) ///
            xlabel(1/`=_N', valuelabel angle(45)) ///
            xtitle("") ytitle("Estimated effect") ///
            title("Treatment effect by outcome") ///
            legend(off) ///
            note("95% confidence intervals. SEs clustered on ${cluster}." ///
                 "Specification: `mainlab'. Source: ${warehouse}.dta.")

        graph export "${figures}/fig02_treatment_effects.pdf", replace
        di as result "Figure exported: ${figures}/fig02_treatment_effects.pdf"
    }
}
