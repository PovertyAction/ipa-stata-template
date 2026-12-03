/*==============================================================================
DESCRIPTIVE STATISTICS
================================================================================

Purpose:     Summary statistics for the analysis sample, overall and by round.

Inputs:      ${data_final}/analysis_data.dta
Outputs:     ${tables}/${tab_descriptives}.tex
             ${tables}/${tab_descriptives}_by_round.tex

Notes:       Variables shown come from the outcome families and controls
             defined in _specs.do, so this table stays in step with what the
             analysis actually estimates.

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
di "DESCRIPTIVE STATISTICS"
di "{hline 70}"

use "${data_final}/analysis_data.dta", clear
keep ${sample_if}

di as text "Analysis sample: `=_N' observations"

// Everything the analysis touches: outcomes from every family, plus controls
local sumvars ""
foreach fam of global families {
    local sumvars "`sumvars' ${fam_`fam'}"
}
local sumvars "`sumvars' ${controls} ${treatment}"
local sumvars : list uniq sumvars

/*==============================================================================
                            OVERALL
==============================================================================*/

estimates clear
eststo overall: quietly estpost summarize `sumvars', detail

esttab overall using "${tables}/${tab_descriptives}.tex", ///
    replace ///
    cells("mean(fmt(2)) sd(fmt(2)) min(fmt(2)) max(fmt(2)) count(fmt(0))") ///
    label booktabs nonumber ///
    title("Descriptive statistics, analysis sample") ///
    note("Sample restricted to the analysis sample defined in 01_construct/02b_construct_vars.do.")

di as result "Table exported: ${tables}/${tab_descriptives}.tex"

/*==============================================================================
                            BY ROUND
==============================================================================*/

// Only meaningful with more than one round.
// `clean' strips the quotes levelsof puts around string values; without it,
// `r' below would expand to "baseline" WITH quotes and every use would break.
quietly levelsof round, local(rlist) clean
local n_rounds : word count `rlist'

if `n_rounds' > 1 {

    estimates clear
    local mtitles ""
    foreach r of local rlist {
        eststo d_`r': quietly estpost summarize `sumvars' if round == "`r'"
        local mtitles `"`mtitles' "`r'""'
    }

    esttab d_* using "${tables}/${tab_descriptives}_by_round.tex", ///
        replace ///
        cells("mean(fmt(2)) sd(fmt(2))") ///
        label booktabs ///
        title("Descriptive statistics by round") ///
        mtitles(`mtitles')

    di as result "Table exported: ${tables}/${tab_descriptives}_by_round.tex"
}
else {
    di as text "Only one round (`rlist'); skipping the by-round table."
}

estimates clear

/*==============================================================================
                            SCREEN SUMMARY
==============================================================================*/

summarize `sumvars'

// Report missingness explicitly: a table of means hides how much is missing
di _n "MISSING VALUES IN ANALYSIS SAMPLE:"
foreach v of local sumvars {
    quietly count if missing(`v')
    if r(N) > 0 di as text "  `v': " r(N) " missing"
}
