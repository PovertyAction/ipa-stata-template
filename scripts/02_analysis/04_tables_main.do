/*==============================================================================
MAIN RESULTS TABLES
================================================================================

Purpose:     Turn the results warehouse into the main results tables, one per
             outcome family from the pre-analysis plan.

Inputs:      ${results}/${warehouse}.dta
Outputs:     ${tables}/${tab_main}_<family>.tex   (one per outcome family)

==============================================================================*/

version 17

// This file is run through run.do (just stata-script <path>) or its master,
// which set up the session. Stop with a clear message if that has not happened.
if "${ipa_init}" == "" di as error "Session not set up. Run this file with run.do"
assert "${ipa_init}" != ""

// Analysis specifications (outcome families, spec labels, table formatting)
do "${analysis}/_specs.do"

capture confirm file "${results}/${warehouse}.dta"
if _rc != 0 {
    di as error "Missing ${results}/${warehouse}.dta"
    di as text  "Build the results warehouse first:"
    di as text  `"    do "scripts/02_analysis/03_results_warehouse.do""'
    exit 601
}

/*==============================================================================
                            HELPERS
==============================================================================*/

// Make a label safe to drop into LaTeX. Variable labels routinely contain
// underscores and percent signs, which LaTeX reads as markup.
capture program drop tex_escape
program define tex_escape, rclass
    args s
    local bs = char(92)
    foreach ch in "_" "&" "%" "#" {
        local s = subinstr(`"`s'"', "`ch'", "`bs'`ch'", .)
    }
    return local s `"`s'"'
end

// Decimal places, read from ${tab_format} so the setting stays in _specs.do.
local bdec  = 3
local sedec = 3
if regexm("${tab_format}", "b\(([0-9]+)\)")  local bdec  = regexs(1)
if regexm("${tab_format}", "se\(([0-9]+)\)") local sedec = regexs(1)

local nspec : word count ${specs}

di as text "Specifications per outcome: `nspec'"
di as text "Decimals: coefficient `bdec', standard error `sedec'"

/*==============================================================================
                    ONE TABLE PER OUTCOME FAMILY
==============================================================================*/

foreach fam of global families {

    local famname "${famname_`fam'}"

    di _n "{hline 70}"
    di "FAMILY: `famname'"
    di "{hline 70}"

    use "${results}/${warehouse}.dta", clear
    keep if outcome_family == "`fam'"

    if _N == 0 {
        di as error "  no rows in the warehouse for family `fam'; skipping table"
        continue
    }

    // Row numbers, so a cell can be read out by position below.
    quietly generate long _rowid = _n

    /*--------------------------------------------------------------------------
                            BUILD THE ROWS

        Columns are outcome x specification, in the order the pre-analysis plan
        lists them, which is the order _specs.do lists them in.
    --------------------------------------------------------------------------*/

    local ncols   = 0
    local head    ""      // outcome names, spanning their specifications
    local numbers ""      // (1) (2) (3) ...
    local speccol ""      // specification label, one per column
    local rowb    ""      // estimate, with stars
    local rowse   ""      // standard error, in parentheses
    local rowmean ""      // control group mean
    local rowN    ""      // observations
    local rowclus ""      // clusters
    local rowr2   ""      // r-squared

    foreach y of global fam_`fam' {

        // An outcome the warehouse has no rows for was skipped upstream
        // (usually because it is not collected in every round).
        quietly count if outcome == "`y'"
        if r(N) == 0 {
            di as error "  `y' not in the warehouse; leaving it out of the table"
            continue
        }

        // Columns contributed by THIS outcome, counted as they are built, so
        // the heading spans the columns that actually exist.
        local ycols = 0

        foreach s of global specs {

            quietly count if outcome == "`y'" & spec_id == "`s'"
            if r(N) != 1 {
                di as error "  `y' / `s': expected one warehouse row, found `r(N)'; skipping column"
                continue
            }

            quietly summarize _rowid if outcome == "`y'" & spec_id == "`s'", meanonly
            local i = r(min)

            local ++ncols
            local ++ycols
            local numbers "`numbers' & (`ncols')"

            tex_escape "${speclabel_`s'}"
            local speccol "`speccol' & `r(s)'"

            // Stars, from the thresholds in ${star_levels}. The list runs from
            // the loosest threshold to the strictest, so the last one that the
            // p-value clears is the one that applies.
            local p = p_value[`i']
            local stars ""
            local sl "${star_levels}"
            local nsl : word count `sl'
            forvalues k = 1(2)`nsl' {
                local sym : word `k' of `sl'
                local thr : word `=`k' + 1' of `sl'
                if `p' < `thr' local stars "`sym'"
            }

            // strtrim throughout: string() pads to the format width, and the
            // padding would show up inside the LaTeX cells.
            local b    = strtrim(string(estimate[`i'],     "%20.`bdec'f"))
            local se   = strtrim(string(stderr[`i'],       "%20.`sedec'f"))
            local mc   = strtrim(string(mean_control[`i'], "%20.`bdec'f"))
            local nobs = strtrim(string(N[`i'],            "%20.0fc"))
            local nclu = strtrim(string(N_clust[`i'],      "%20.0fc"))
            local r2s  = strtrim(string(r2[`i'],           "%20.3f"))

            local rowb    "`rowb' & `b'`stars'"
            local rowse   "`rowse' & (`se')"
            local rowmean "`rowmean' & `mc'"
            local rowN    "`rowN' & `nobs'"
            local rowclus "`rowclus' & `nclu'"
            local rowr2   "`rowr2' & `r2s'"
        }

        if `ycols' > 0 {
            quietly summarize _rowid if outcome == "`y'", meanonly
            local firstrow = r(min)
            tex_escape `"`=outcome_label[`firstrow']'"'
            local head "`head' & \multicolumn{`ycols'}{c}{`r(s)'}"
        }
    }

    if `ncols' == 0 {
        di as error "  no usable columns for family `fam'; skipping table"
        continue
    }

    /*--------------------------------------------------------------------------
                            WRITE THE TABLE
    --------------------------------------------------------------------------*/

    tex_escape "`famname'"
    local famname_tex "`r(s)'"

    tex_escape "${treatment}"
    local treat_tex "`r(s)'"

    local sha = git_sha[1]
    local built = build_time[1]

    local texfile "${tables}/${tab_main}_`fam'.tex"

    file open fh using "`texfile'", write replace text

    file write fh "% Generated by 02_analysis/04_tables_main.do from the results warehouse." _n
    file write fh "% Commit `sha', built `built'. Do not edit by hand." _n
    file write fh "\begin{table}[htbp]" _n
    file write fh "\centering" _n
    file write fh `"\caption{Treatment effects: `famname_tex'}"' _n
    file write fh "\begin{tabular}{l*{`ncols'}{c}}" _n
    file write fh "\toprule" _n
    file write fh `"`head' \\"' _n
    file write fh `"`numbers' \\"' _n
    file write fh "\midrule" _n
    file write fh `"`speccol' \\"' _n
    file write fh "\midrule" _n
    file write fh `"`treat_tex' `rowb' \\"' _n
    file write fh `"`rowse' \\"' _n
    file write fh "\midrule" _n
    file write fh `"Control mean `rowmean' \\"' _n
    file write fh `"Observations `rowN' \\"' _n
    file write fh `"Clusters `rowclus' \\"' _n
    file write fh `"R-squared `rowr2' \\"' _n
    file write fh "\bottomrule" _n
    file write fh "\end{tabular}" _n
    // minipage rather than tablenotes: tablenotes needs the threeparttable
    // package, and a template should compile in a bare LaTeX document.
    file write fh `"\begin{minipage}{\textwidth}\footnotesize\vspace{0.5em}"' _n
    file write fh `"Standard errors clustered on ${cluster} in parentheses."' _n
    file write fh `"Significance: ${star_levels}."' _n
    file write fh `"Control mean is the mean of the outcome among control observations in the estimation sample."' _n
    file write fh `"\end{minipage}"' _n
    file write fh "\end{table}" _n

    file close fh

    di as result "Table exported: `texfile'   (`ncols' columns)"
}

capture program drop tex_escape

di _n "{hline 70}"
di "MAIN RESULTS TABLES COMPLETE"
di "Every number above came from ${results}/${warehouse}.dta"
di "{hline 70}"
