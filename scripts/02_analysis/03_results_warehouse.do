/*==============================================================================
RESULTS WAREHOUSE
================================================================================

Purpose:     Estimate the pre-specified treatment effects and store every
             number in ONE tidy dataset, so that tables, figures and the
             numbers quoted in reports all come from the same place and
             nothing is estimated twice.

Inputs:      ${data_final}/analysis_data.dta
Outputs:     ${results}/${warehouse}.dta

Structure:   One row per outcome per specification, holding the coefficient on
             ${treatment}. Columns follow docs/results_warehouse_codebook.xlsx.

Specification:
  Everything estimated here comes from _specs.do: the treatment variable, the
  controls, the fixed effects, the clustering, the outcome families, and the
  list of specifications in ${specs}. Nothing in this file invents a variable
  list of its own, so a revision to the pre-analysis plan is a change to
  _specs.do instead of here.

==============================================================================*/

version 17

// This file is run through run.do (just stata-script <path>) or its master,
// which set up the session. Stop with a clear message if that has not happened.
if "${ipa_init}" == "" di as error "Session not set up. Run this file with run.do"
assert "${ipa_init}" != ""

// Analysis specifications (treatment, controls, outcome families, ${specs})
do "${analysis}/_specs.do"

// Use analysis data.
use "${data_final}/analysis_data.dta", clear
keep ${sample_if}

di as text "Analysis sample  : `=_N' observations"
di as text "Outcome families : ${families}"
di as text "Specifications   : ${specs}"

/*==============================================================================
                            OPEN THE WAREHOUSE
==============================================================================*/

// postfile collects one row per estimate without disturbing the data in
// memory, which is what lets the regressions run on the analysis sample while
// the results accumulate elsewhere.
//

tempfile warehouse_tmp

postfile WH ///
    str32  outcome            ///
    str80  outcome_label      ///
    str31  outcome_family     ///
    str16  spec_id            ///
    str244 spec_cmd           ///
    str23  coef_term          ///
    double estimate           ///
    double stderr             ///
    double t_stat             ///
    double p_value            ///
    double ci_lb              ///
    double ci_ub              ///
    long   N                  ///
    long   N_clust            ///
    double r2                 ///
    double mean_control       ///
    double sd_control         ///
    double share_gt0_control  ///
    str7   git_sha            ///
    str20  build_time         ///
    using "`warehouse_tmp'", replace

/*==============================================================================
                            ESTIMATE
==============================================================================*/

local n_rows    = 0
local n_skipped = 0

foreach fam of global families {

    di _n "{hline 70}"
    di "FAMILY: ${famname_`fam'}   (outcomes: ${fam_`fam'})"
    di "{hline 70}"

    foreach y of global fam_`fam' {

        // Skip an outcome that does not exist rather than failing the whole
        // warehouse: a PAP often lists outcomes collected in only some rounds.
        capture confirm variable `y'
        if _rc != 0 {
            di as error "  outcome `y' not found; skipping"
            local ++n_skipped
            continue
        }

        // Fall back to the variable name when a label was never set, so the
        // warehouse always has something printable.
        local ylab : variable label `y'
        if "`ylab'" == "" local ylab "`y'"
        local ylab = substr(`"`ylab'"', 1, 80)

        foreach s of global specs {

            local rhs "${specvars_`s'}"
            local cmd "regress `y' `rhs', vce(cluster ${cluster})"

            capture quietly `cmd'
            if _rc != 0 {
                di as error "  `y' / `s': estimation failed (rc = `=_rc'); skipping"
                local ++n_skipped
                continue
            }

            // r(table) holds the estimate, its standard error, t, p and the
            // confidence interval exactly as regress reports them, so the
            // warehouse cannot drift from the printed output.
            matrix rt = r(table)
            local tcol = colnumb(rt, "${treatment}")
            if missing(`tcol') {
                di as error "  `y' / `s': ${treatment} not in the estimates; skipping"
                local ++n_skipped
                continue
            }

            local b   = rt[rownumb(rt, "b"),      `tcol']
            local se  = rt[rownumb(rt, "se"),     `tcol']
            local t   = rt[rownumb(rt, "t"),      `tcol']
            local p   = rt[rownumb(rt, "pvalue"), `tcol']
            local lb  = rt[rownumb(rt, "ll"),     `tcol']
            local ub  = rt[rownumb(rt, "ul"),     `tcol']

            local n_obs   = e(N)
            local n_clust = e(N_clust)
            local r2      = e(r2)

            /*------------------------------------------------------------------
                CONTROL-GROUP REFERENCE STATISTICS

                Computed on e(sample), the observations the regression actually
                used, so the control mean printed under a table describes the
                same people the estimate is about.
            ------------------------------------------------------------------*/

            quietly summarize `y' if e(sample) & ${treatment} == 0
            local mean_control = r(mean)
            local sd_control   = r(sd)
            local n_control    = r(N)

            local share_gt0 = .
            if `n_control' > 0 {
                quietly count if e(sample) & ${treatment} == 0 & `y' > 0 & !missing(`y')
                local share_gt0 = r(N) / `n_control'
            }

            post WH ("`y'") (`"`ylab'"') ("`fam'") ("`s'") (`"`cmd'"') ("${treatment}") ///
                (`b') (`se') (`t') (`p') (`lb') (`ub') ///
                (`n_obs') (`n_clust') (`r2') ///
                (`mean_control') (`sd_control') (`share_gt0') ///
                ("`git_sha'") ("`build_time'")

            local ++n_rows
            di as text "  stored: `y' / `s'   b = " %9.4f `b' "   p = " %6.4f `p'
        }
    }
}

postclose WH

/*==============================================================================
                            LABEL AND SAVE
==============================================================================*/

use "`warehouse_tmp'", clear

// An empty warehouse means every outcome was missing or every regression
// failed. That must stop the pipeline, not produce an empty table later.
if _N == 0 {
    di as error "No estimates were stored."
    di as error "Check that the outcomes in ${families} exist in analysis_data.dta."
    exit 2000
}

// strL last: it is what the codebook asks for, and nothing below demotes it.
recast strL spec_cmd

label variable outcome           "Outcome variable name"
label variable outcome_label     "Outcome variable label"
label variable outcome_family    "Outcome family (pre-analysis plan)"
label variable spec_id           "Specification ID (see _specs.do)"
label variable spec_cmd          "Command estimated"
label variable coef_term         "Term the estimate refers to"
label variable estimate          "Coefficient"
label variable stderr            "Standard error"
label variable t_stat            "t statistic"
label variable p_value           "p value"
label variable ci_lb             "95% CI, lower bound"
label variable ci_ub             "95% CI, upper bound"
label variable N                 "Observations"
label variable N_clust           "Clusters"
label variable r2                "R-squared"
label variable mean_control      "Control group mean"
label variable sd_control        "Control group SD"
label variable share_gt0_control "Control group share above zero"
label variable git_sha           "Commit the estimates were built from"
label variable build_time        "When the estimates were built"

order outcome outcome_label outcome_family spec_id spec_cmd coef_term ///
      estimate stderr t_stat p_value ci_lb ci_ub ///
      N N_clust r2 mean_control sd_control share_gt0_control ///
      git_sha build_time

sort outcome_family outcome spec_id

// One row per outcome per specification. This also catches an outcome listed
// in two families by mistake, which would otherwise be plotted twice.
capture isid outcome spec_id
if _rc != 0 {
    di as error "Duplicate outcome/specification rows in the warehouse."
    di as error "The usual cause is one outcome listed in two families in _specs.do."
    duplicates list outcome spec_id
    exit 459
}

// No compress on purpose: the dataset is a few dozen rows, and a stable,
// documented set of storage types is worth more here than a few hundred bytes.
label data "Results warehouse, built `build_time' (`git_sha')"
save "${results}/${warehouse}.dta", replace

di _n "{hline 70}"
di as result "Saved: ${results}/${warehouse}.dta"
di as text   "  Rows stored   : `n_rows'"
di as text   "  Skipped       : `n_skipped'"
di as text   "  Commit        : `git_sha'"
di "{hline 70}"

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
//
// A corrected p-value belongs in the warehouse as a column of its own, next to
// p_value, so that a table can report both.

di _n "{hline 70}"
di "NOTE: no multiple-hypothesis correction has been applied."
di "See the end of 02_analysis/03_results_warehouse.do for how to add one."
di "{hline 70}"
