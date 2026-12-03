/*==============================================================================
CONSTRUCT TREATMENT ASSIGNMENT  --  PLACEHOLDER
================================================================================

Purpose:     Provide a treatment indicator so the analysis pipeline runs out of
             the box on the template's sample data.

Inputs:      the panel, ALREADY IN MEMORY
Outputs:     none directly; adds `treatment' to the data in memory

  >>> REPLACE THIS FILE IN A REAL PROJECT. <<<

  The sample data ships without a treatment assignment, so this file invents
  one at random. That makes every table and figure in 02_analysis/ runnable as
  a demonstration, and it means the estimated effects are null by construction.
  They are not findings.

  In a real project, treatment assignment comes from your randomisation, not
  from here. Replace the body of this file with a merge against the assignment
  file your randomisation produced, e.g.

      merge m:1 ${id} using "${data_raw}/assignment.dta", ///
          assert(match) nogenerate keep(match)

Notes:       - Assignment is at the UNIT level, so a household keeps the same
               arm in every round. Assigning per observation would be wrong:
               it would let a household be treated at endline but not baseline.
             - Sorting on the ID before randomising, with both seed and
               sortseed set, is what makes the draw reproducible.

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

if _N == 0 {
    di as error "No data in memory. Run 00_master_construct.do instead."
    exit 2000
}

di _n(2) "{hline 70}"
di "CONSTRUCTING TREATMENT (PLACEHOLDER - replace in a real project)"
di "{hline 70}"

/*==============================================================================
                    ASSIGN AT THE UNIT LEVEL
==============================================================================*/

// Reproducible randomisation: fixed seed, fixed sort order, sorted on the
// unique ID before any random number is drawn.
set seed ${seed}
set sortseed ${seed}
sort ${id} round_num

// One draw per unit, not per observation
tempvar unit_tag unit_draw
egen byte `unit_tag' = tag(${id})
generate double `unit_draw' = runiform() if `unit_tag' == 1

// Spread the unit's draw to all of that unit's rows
bysort ${id} (`unit_draw'): replace `unit_draw' = `unit_draw'[1]

generate byte treatment = (`unit_draw' > 0.5)
label variable treatment "Assigned to treatment (PLACEHOLDER - not a real assignment)"

label define treat_lbl 0 "Control" 1 "Treatment", replace
label values treatment treat_lbl

/*==============================================================================
                    CHECK
==============================================================================*/

// Treatment must not vary within a unit
quietly bysort ${id}: egen double _tmean = mean(treatment)
quietly count if treatment != _tmean
assert r(N) == 0
drop _tmean

di _n "TREATMENT ASSIGNMENT:"
tabulate treatment, missing
