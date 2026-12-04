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
// 01_construct/02b_construct_vars.do, applied here.
global sample_if "if analysis_sample == 1"

/*------------------------------------------------------------------------------
    SPECIFICATION
------------------------------------------------------------------------------*/

// Controls included in the main specification
global controls "age age_squared female education"

// Variable to cluster standard errors on. Set to the level at which treatment
// was assigned. With an individually randomised design and one observation per
// person per round, clustering on the unit is the honest choice for a panel.
global cluster "${id}"

// Fixed effects for the main specification, as a varlist of i. terms.
// Leave empty if the design does not call for them.
global fe "i.round_num"

/*------------------------------------------------------------------------------
    OUTCOME FAMILIES (from the pre-analysis plan)
------------------------------------------------------------------------------*/

// Group outcomes into the families the PAP pre-specifies. Grouping matters for
// two reasons: tables are organised by family, and any multiple-hypothesis
// correction is applied WITHIN a family, not across all outcomes at once.
global fam_income    "log_income income_z"
global fam_education "education educ_level"

// Every family, for loops that run over all of them
global families "income education"

// Readable names for table titles, one per family above
global famname_income    "Income"
global famname_education "Education"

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

/*------------------------------------------------------------------------------
    TABLE FORMATTING
------------------------------------------------------------------------------*/

global star_levels "* 0.10 ** 0.05 *** 0.01"
global tab_format  "b(3) se(3) label booktabs"
