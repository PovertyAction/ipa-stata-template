/*==============================================================================
BALANCE TABLE
================================================================================

Purpose:     Show that treatment and control groups are comparable on baseline
             characteristics. Usually Table 1 of the pre-analysis plan.

Inputs:      ${data_final}/analysis_data.dta
Outputs:     ${tables}/${tab_balance}.tex

Notes:       - Balance is tested on the FIRST round only. Testing it on the
               pooled panel would mix baseline balance with post-treatment
               differences, which is exactly what balance is meant to rule out.
             - Uses iebaltab from ietoolkit when available, which is IPA/DIME's
               standard balance command, and falls back to a plain regression
               table otherwise.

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
di "BALANCE TABLE"
di "{hline 70}"

use "${data_final}/analysis_data.dta", clear

// Restrict to the first round: balance is a baseline property
local first_round : word 1 of ${rounds}
keep if round == "`first_round'"
di as text "Balance tested on round: `first_round' (`=_N' observations)"

keep ${sample_if}

/*==============================================================================
                            BALANCE TABLE
==============================================================================*/

capture which iebaltab
if _rc == 0 {

    // Notes on options: iebaltab has no title(). texcaption() exists but may
    // only be used with texdocument, which emits a standalone LaTeX document
    // rather than a fragment you can \input. We want a fragment, so the table
    // is described with addnote() instead.
    // ftest adds the joint orthogonality test as a row of the table.
    iebaltab ${balance_vars}, ///
        groupvar(${treatment}) ///
        savetex("${tables}/${tab_balance}.tex") ///
        replace ///
        rowvarlabels ///
        total ///
        ftest ///
        format(%9.2f) ///
        addnote("Balance at `first_round'. Treatment in the template's sample data is a placeholder.")

    di as result "Table exported: ${tables}/${tab_balance}.tex"
}
else {
    di as error "iebaltab not found; using a regression-based fallback."
    di as text  "Install it with: just stata-install-packages"

    eststo clear

    // NOTE the unbraced $balance_vars on the next line. A line that BOTH
    // opens a block and contains a braced global breaks Stata inside a branch
    // that is not taken: while skipping a block Stata does not expand macros,
    // so it counts the "{" of "${" as a real brace, loses track of the
    // nesting, and fails with "code follows on the same line as open brace".
    // Writing $name instead of ${name} on such a line avoids it.
    foreach v of varlist $balance_vars {
        eststo bal_`v': quietly regress `v' ${treatment}, robust
    }

    esttab bal_* using "${tables}/${tab_balance}.tex", ///
        replace ///
        ${tab_format} ///
        star(${star_levels}) ///
        title("Balance at `first_round'") ///
        nonumbers mtitles(${balance_vars})

    eststo clear
    di as result "Table exported: ${tables}/${tab_balance}.tex"
}

/*==============================================================================
                            JOINT TEST
==============================================================================*/

// A single test of whether baseline characteristics jointly predict treatment.
// Reported alongside the per-variable tests, because with enough variables one
// or two will differ by chance.
quietly regress ${treatment} ${balance_vars}, robust
test ${balance_vars}
di as text "Joint F-test that baseline characteristics predict treatment:"
di as text "  F = " %6.3f r(F) "   p = " %6.4f r(p)
