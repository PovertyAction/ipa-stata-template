/*==============================================================================
ANALYSIS SPECIFICATIONS
================================================================================

Purpose:     Define the estimating specification and the outcome families ONCE,
             so that every table and figure in the analysis pipeline uses the
             same definitions, and a change to the pre-analysis plan is a
             change to this one file.

Inputs:      none
Outputs:     none (defines global macros only)

How to use this file:
  Analysis do-files refer to ${controls}, ${cluster}, ${fam_*} and never write
  a variable list of their own. If you find yourself typing a control list
  inside an analysis file, add it here instead. That is the whole point: a
  reviewer can read this file and know what every regression in the project
  estimated.

Notes:       - Loaded by 00_master_analysis.do before anything else, and by
               each analysis file when run on its own.
             - Table numbers map to the pre-analysis plan. Keeping the numbers
               here makes it obvious when a PAP table has no code behind it.

==============================================================================*/

version 17

/*------------------------------------------------------------------------------
    TREATMENT AND SAMPLE
------------------------------------------------------------------------------*/

// The treatment indicator estimated throughout
global treatment "treatment"

// The sample restriction applied to every specification. Defined once in
// 01_construct/01_construct_panel.do, applied here.
global sample_if "if analysis_sample == 1"

/*------------------------------------------------------------------------------
    SPECIFICATION
------------------------------------------------------------------------------*/

// Controls included in the main specification.
global controls "age age_squared female"

// Variable to cluster standard errors on. Set to the level at which treatment
// was assigned. With an individually randomised design and one observation per
// person per round, clustering on the unit is the honest choice for a panel.
global cluster "${id}"

// Fixed effects for the main specification, as a varlist of i. terms.
// Leave empty if the design does not call for them.
global fe "i.round_num"

/*------------------------------------------------------------------------------
    THE SPECIFICATIONS ESTIMATED FOR EVERY OUTCOME
------------------------------------------------------------------------------*/

// Every outcome is estimated once per spec listed here, and each estimate
// becomes one row of the results warehouse. Listing them here rather than
// inside the estimating file means a new specification is added in one place
// and appears automatically in the warehouse, the tables and the figures.
//
// For each ID below, define TWO globals:
//   specvars_<id>  the right-hand side, treatment first
//   speclabel_<id> the column heading tables should use
//
// Keep the IDs short: the warehouse stores spec_id as str16.
global specs "fe_only fe_controls"

global specvars_fe_only     "${treatment} ${fe}"
global specvars_fe_controls "${treatment} ${controls} ${fe}"

global speclabel_fe_only     "Round FE"
global speclabel_fe_controls "Round FE + controls"

// The headline specification: the one a figure or a sentence in a report
// quotes when it quotes a single number. Must be one of ${specs}.
global spec_main "fe_controls"

/*------------------------------------------------------------------------------
    OUTCOME FAMILIES (from the pre-analysis plan)
------------------------------------------------------------------------------*/

// Group outcomes into the families the PAP pre-specifies. Grouping matters for
// two reasons: tables are organised by family, and any multiple-hypothesis
// correction is applied WITHIN a family, not across all outcomes at once.
//
// For each family listed in ${families}, define TWO globals:
//   fam_<name>      the outcome variables in that family
//   famname_<name>  the heading tables and logs should print
// The fam_ prefix is not decoration: every analysis file loops over
// ${fam_`fam'}, so a family defined without it is silently empty.
global fam_income    "log_income income_z"
global fam_education "education educ_level"

global famname_income    "Income"
global famname_education "Education"

// Every family, for loops that run over all of them
global families "income education"

/*------------------------------------------------------------------------------
    BASELINE CHARACTERISTICS (for the balance table)
------------------------------------------------------------------------------*/

global balance_vars "age female education income"

/*------------------------------------------------------------------------------
    TABLE NUMBERING (maps outputs to the pre-analysis plan)
------------------------------------------------------------------------------*/

// Keeping the mapping explicit means an output file can always be traced back
// to the PAP table it answers.
global tab_balance      "tab01_balance"
global tab_descriptives "tab02_descriptives"
global tab_main         "tab03_main"
global tab_robustness   "tab04_robustness"

// The results warehouse, written to ${results} by 03_results_warehouse.do and
// read by every file that reports a number from it.
global warehouse "results_warehouse"

/*------------------------------------------------------------------------------
    TABLE FORMATTING
------------------------------------------------------------------------------*/

global star_levels "* 0.10 ** 0.05 *** 0.01"
global tab_format  "b(3) se(3) label booktabs"
