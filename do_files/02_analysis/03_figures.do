/*==============================================================================
FIGURES
================================================================================

Purpose:     Produce the figures that accompany the main results.

Inputs:      ${data_final}/analysis_data.dta
Outputs:     ${figures}/fig01_outcome_distribution.pdf
             ${figures}/fig02_treatment_effects.pdf

Notes:       Uses the ipaplots scheme for IPA branding when it is installed,
             falling back to a built-in scheme otherwise, so the pipeline runs
             on a machine without it.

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
    note("Analysis sample. Treatment is a placeholder in the template's sample data.")

graph export "${figures}/fig01_outcome_distribution.pdf", replace
di as result "Figure exported: ${figures}/fig01_outcome_distribution.pdf"

/*==============================================================================
                    FIGURE 2: TREATMENT EFFECTS ACROSS OUTCOMES
==============================================================================*/

// A coefficient plot of the treatment effect on every pre-specified outcome,
// which is usually a clearer summary of a family than the table is.
estimates clear
local plotlist ""

foreach fam of global families {
    foreach v of global fam_`fam' {
        capture confirm variable `v'
        if _rc == 0 {
            eststo e_`v': quietly regress `v' ${treatment} ${controls} ${fe}, ///
                vce(cluster ${cluster})
            local plotlist "`plotlist' e_`v'"
        }
    }
}

capture which coefplot
if _rc == 0 {
    coefplot `plotlist', ///
        keep(${treatment}) ///
        vertical ///
        yline(0) ///
        xlabel(, angle(45)) ///
        title("Treatment effect by outcome") ///
        ytitle("Estimated effect") ///
        note("95% confidence intervals. SEs clustered on ${cluster}.")

    graph export "${figures}/fig02_treatment_effects.pdf", replace
    di as result "Figure exported: ${figures}/fig02_treatment_effects.pdf"
}
else {
    di as error "coefplot not installed; skipping figure 2."
    di as text  "Install it with: just stata-install-packages"
}

estimates clear
