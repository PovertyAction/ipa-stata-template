/*==============================================================================
COMMON ANALYSIS FUNCTIONS
================================================================================

Project:     [Project Name]
Author:      [Author Name]
Date:        `c(current_date)'
Description: Reusable functions implementing IPA best practices
             - Data key verification and validation
             - Standardized regression output
             - Data quality checks and reporting
             - Error handling and defensive programming

Notes:       - Loaded automatically by globals.do
             - All functions follow abstraction principles
             - Implements IPA and Data Carpentry best practices

References:
- Gentzkow & Shapiro: "Code and Data for the Social Sciences"
- IPA Data Cleaning Guide: https://data.poverty-action.org/data-cleaning/
- Data Carpentry Stata: https://datacarpentry.github.io/stata-economics/

==============================================================================*/

version 17

/*==============================================================================
                    DATA KEY VERIFICATION
==============================================================================*/

// Function: verify_keys
// Purpose: Verify unique identifiers meet IPA standards
// Usage: verify_keys participant_id survey_round
//        verify_keys id, signame("baseline_livestock")
// Option signame() records a data signature under logs/signatures/<name>.dta
// and compares against it on later runs, so you are told when data changed.
// Give every caller a distinct name, or they overwrite each other.
capture program drop verify_keys
program define verify_keys
    syntax varlist [, SIGname(string)]

    di _n(2) "{hline 60}"
    di "UNIQUE KEY VERIFICATION"
    di "{hline 60}"

    // Test 1: Key uniqueness
    di "Testing key uniqueness for: `varlist'"
    capture isid `varlist'
    if _rc != 0 {
        di as error "CRITICAL ERROR: Keys are not unique!"
        di as error "Variables: `varlist'"
        di as error "This violates fundamental data standards"

        // Show duplicate observations for debugging
        duplicates tag `varlist', gen(_dup_flag)
        count if _dup_flag > 0
        if r(N) > 0 {
            di as error "Number of duplicate observations: " r(N)
            list `varlist' if _dup_flag > 0, clean
        }
        drop _dup_flag

        di as error "Analysis cannot proceed with duplicate keys"
        exit 459
    }
    else {
        di as result "Key uniqueness verified"
    }

    // Test 2: No missing values in keys
    foreach var of varlist `varlist' {
        count if missing(`var')
        if r(N) > 0 {
            di as error "CRITICAL ERROR: Missing values in key variable `var'"
            di as error "Count of missing: " r(N)
            di as error "This violates data standards"
            exit 459
        }
        else {
            di as result "No missing values in `var'"
        }
    }

    // Test 3: Document key structure
    di _n "KEY DOCUMENTATION:"
    di "Analysis unit: " _N " observations"
    di "Key variables: `varlist'"
    foreach var of varlist `varlist' {
        summarize `var', meanonly
        di "  `var': min=" r(min) " max=" r(max)
    }

    // Record a data signature for reproducibility, if the caller named one.
    // Without a name we skip this: a filename shared by every caller would be
    // overwritten on each call and tell you nothing.
    if "`signame'" != "" {
        local sigfile "${logs}/signatures/`signame'.dta"

        // Compare against the previous run before overwriting
        capture confirm file "`sigfile'"
        if _rc == 0 {
            capture datasignature confirm using "`sigfile'"
            if _rc != 0 {
                di as error "NOTE: data for `signame' has changed since the last run"
            }
            else {
                di as result "Data signature unchanged since last run (`signame')"
            }
        }

        datasignature set, reset saving("`sigfile'", replace)
        di as result "Data signature recorded: `signame'"
    }

    di "{hline 60}" _n
end

/*==============================================================================
                    DATA QUALITY CHECKS
==============================================================================*/

// Function: data_quality_report
// Purpose: Comprehensive data quality assessment
// Usage: data_quality_report "dataset_name"
capture program drop data_quality_report
program define data_quality_report
    syntax anything

    local dataset_name `anything'

    di _n(2) "{hline 60}"
    di "DATA QUALITY REPORT: `dataset_name'"
    di "{hline 60}"

    // Basic dataset information
    di "Observations: " _N
    di "Variables: " c(k)
    di "Memory usage: " c(memory) " bytes"

    // Missing data patterns
    di _n "MISSING DATA ANALYSIS:"
    misstable summarize, all

    // Check for completely empty observations
    egen _missing_count = rowmiss(_all)
    count if _missing_count == c(k)
    if r(N) > 0 {
        di as error "WARNING: " r(N) " completely empty observations found"
    }
    drop _missing_count

    // Variable type summary
    di _n "VARIABLE TYPES:"
    describe, simple

    // Flag potential data issues
    di _n "POTENTIAL ISSUES:"
    quietly {
        // Check for variables with no variation
        local no_variation_vars ""
        foreach var of varlist _all {
            capture assert `var' == `var'[1]
            if _rc == 0 {
                local no_variation_vars "`no_variation_vars' `var'"
            }
        }
    }
    if "`no_variation_vars'" != "" {
        di as error "Variables with no variation: `no_variation_vars'"
    }
    else {
        di as result "All variables have variation"
    }

    di "{hline 60}" _n
end

/*==============================================================================
                    STANDARDIZED REGRESSION OUTPUT
==============================================================================*/

// Function: standard_regression
// Purpose: Standardized regression with consistent output format
// Usage: standard_regression depvar "indepvars" "controls" "tablename" "title"
capture program drop standard_regression
program define standard_regression
    syntax anything

    // Parse arguments
    tokenize `anything'
    local depvar `1'
    local indepvars `2'
    local controls `3'
    local tablename `4'
    local title `5'

    di _n(2) "{hline 60}"
    di "STANDARDIZED REGRESSION: `title'"
    di "{hline 60}"

    // Run regression with robust standard errors (IPA standard)
    regress `depvar' `indepvars' `controls', robust

    // Display results
    di _n "Dependent variable: `depvar'"
    di "Key variables: `indepvars'"
    di "Controls: `controls'"
    di "Observations: " e(N)
    di "R-squared: " %9.4f e(r2)

    // Export table with consistent formatting
    capture which outreg2
    if _rc == 0 {
        outreg2 using "${outputs}/tables/`tablename'.tex", ///
            replace tex(pretty) keep(`indepvars') ///
            title("`title'") ///
            addtext("Controls", "`controls'") ///
            ctitle("") ///
            label
        di as result "Table exported to: ${outputs}/tables/`tablename'.tex"
    }
    else {
        di as error "WARNING: outreg2 not installed - table not exported"
        di "Install with: ssc install outreg2"
    }

    // Store estimation for later use
    estimates store `tablename'

    di "{hline 60}" _n
end

/*==============================================================================
                    FILE PATH VALIDATION
==============================================================================*/

// Function: dir_exists
// Purpose: Return 1 in r(exists) if a directory exists, 0 otherwise
// Usage: dir_exists "${data_clean}" followed by  if r(exists) ...
// Notes: `confirm file "path/."' is the idiom this template used to rely on,
//        but on Windows it returns 601 even for directories that do exist, so
//        every folder was reported missing and recreated on every single run.
//        Mata's direxists() is the portable test.
capture program drop dir_exists
program define dir_exists, rclass
    args path

    mata: st_numscalar("__dx", direxists(st_local("path")))
    return scalar exists = __dx
    scalar drop __dx
end

// Function: make_dir
// Purpose: Create a directory, including any missing parent directories
// Usage: make_dir "${data_clean}/baseline"
// Notes: Stata's own mkdir is not recursive, so this recurses to build the
//        parents first. Using native mkdir rather than `shell mkdir' avoids
//        spawning a console window on Windows and the c(os) branching that
//        went with it. `exit' inside a PROGRAM returns from the program only.
capture program drop make_dir
program define make_dir
    args path

    dir_exists "`path'"
    if r(exists) exit                  // already exists, nothing to do

    // Build the parent first, if there is one
    local cut = strrpos("`path'", "/")
    if `cut' > 1 {
        local parent = substr("`path'", 1, `cut' - 1)
        if "`parent'" != "`path'" make_dir "`parent'"
    }

    capture mkdir "`path'"
end

// Function: round_scan
// Purpose: Read a round's cleaning folder and report what is in it
// Usage: round_scan baseline
//          local path    "`r(path)'"      // the folder, absolute
//          local files   "`r(files)'"     // every .do file, in run order
//          local modules "`r(modules)'"   // topic stems of the module files
// Notes: The folder's contents ARE the configuration; nothing lists them.
//        Files run in filename order, which is why 01_import_raw.do runs
//        first and 99_merge_modules.do runs last. A module NN_<topic>.do
//        has the stem <topic> and is expected to write <topic>.dta.
//        Called with no argument, it scans ${round}.
capture program drop round_scan
program define round_scan, rclass
    args rname

    if "`rname'" == "" local rname "${round}"

    // ${rounds} and ${round_folders} are built by globals.do and line up
    // position by position, so the folder is found by position. The round
    // name is used rather than the file's own location because Stata has no
    // c() value for the do-file currently running (c(filename) is the last
    // dataset used or saved, which is a different thing entirely).
    local pos : list posof "`rname'" in global(rounds)
    if `pos' == 0 {
        di as error "Unknown round: `rname'"
        di as error "Round folders found under ${cleaning} give: ${rounds}"
        exit 198
    }

    local folder : word `pos' of ${round_folders}
    local path "${cleaning}/`folder'"

    // respectcase: see the long note in globals.do. Listing every entry and
    // filtering here, rather than matching "*.do", means a file named
    // Income.DO gets reported instead of silently skipped -- under
    // respectcase the pattern match is case-sensitive.
    local entries : dir "`path'" files "*", respectcase
    local entries : list sort entries

    local files   ""
    local modules ""

    foreach f of local entries {

        if substr("`f'", 1, 1) == "." continue
        if strlower(substr("`f'", -3, 3)) != ".do" continue

        if substr("`f'", -3, 3) != ".do" {
            di as error "`folder'/`f': use a lowercase .do extension."
            exit 198
        }

        // The extension was checked by position just above, so validate the
        // stem on its own. A pattern ending in \.do$ would work, but Stata's
        // macro parser treats both the backslash and the dollar sign
        // specially, and that is a trap in a file people copy from.
        local stem = substr("`f'", 1, length("`f'") - 3)

        if !regexm("`stem'", "^[0-9][0-9]_[A-Za-z0-9_]+$") {
            di as error _n "Not a usable file name: `folder'/`f'"
            di as text  "Files in a round folder must be named NN_<name>.do,"
            di as text  "for example 03_income.do. The number sets the order"
            di as text  "they run in: 01 is the import, 99 is the merge."
            exit 198
        }

        local files "`files' `f'"

        // Anything that is neither the import nor the merge is a topic module.
        if "`f'" == "01_import_raw.do"    continue
        if "`f'" == "99_merge_modules.do" continue

        // A missing prefix compares as larger than 98 in Stata, so a stem
        // that somehow got past the pattern above still stops here.
        local pfx = real(substr("`stem'", 1, 2))
        if `pfx' < 2 | `pfx' > 98 {
            di as error "`folder'/`f': 01_ is reserved for the import and 99_"
            di as error "for the merge. Number topic modules 02 to 98."
            exit 198
        }

        local topic = strlower(regexr("`stem'", "^[0-9][0-9]_", ""))
        local modules "`modules' `topic'"
    }

    local files   : list clean files
    local modules : list clean modules

    return local folder  "`folder'"
    return local path    "`path'"
    return local files   "`files'"
    return local modules "`modules'"
end

// Function: validate_paths
// Purpose: Report whether the expected project folders exist
// Usage: validate_paths
// Notes: Reports only. globals.do already creates these folders with make_dir,
//        so this is a diagnostic you run when something looks wrong, not a
//        step the pipeline depends on.
capture program drop validate_paths
program define validate_paths

    di _n(2) "{hline 60}"
    di "PROJECT FOLDERS"
    di "{hline 60}"

    foreach dir in "${data_raw}" "${data_clean}" "${data_final}" ///
                   "${tables}" "${figures}" "${logs}" {
        dir_exists "`dir'"
        if r(exists) {
            di as result "ok     : `dir'"
        }
        else {
            di as error "MISSING: `dir'"
        }
    }

    di "{hline 60}" _n
end

/*==============================================================================
                    ANALYSIS PIPELINE VALIDATION
==============================================================================*/

// Function: validate_pipeline
// Purpose: Check pipeline dependencies before running analysis
// Usage: validate_pipeline [, files("file1" "file2" ...) packages("pkg1" "pkg2" ...)]
// Example: validate_pipeline, files("data/raw/baseline.dta" "data/raw/endline.dta") packages("estout" "outreg2")
capture program drop validate_pipeline
program define validate_pipeline
    syntax [, files(string) packages(string)]

    di _n(2) "{hline 60}"
    di "PIPELINE DEPENDENCY VALIDATION"
    di "{hline 60}"

    // Check for required input files (if specified)
    //
    // Callers pass FULL paths, built from the path globals, e.g.
    //     validate_pipeline, files("${data_raw}/${round}/survey.csv")
    // Resolving against ${project_path} (as this used to) is wrong as soon as
    // config.do points data_root at a shared drive outside the repo.
    //
    // `foreach ... of local' respects the quoting, so paths containing spaces
    // survive. The old `foreach ... in' split "Box Sync" into two filenames.
    if `"`files'"' != "" {
        di _n "Checking required files..."
        foreach file of local files {
            capture confirm file `"`file'"'
            if _rc != 0 {
                di as error `"CRITICAL: Missing required file: `file'"'
                di as error "Pipeline cannot proceed"
                exit 601
            }
            else {
                di as result `"Found: `file'"'
            }
        }
    }
    else {
        di _n "No required files specified - skipping file validation"
    }

    // Check for required packages (default to common IPA packages if not specified)
    if "`packages'" == "" {
        local packages "estout outreg2 missings"
        di _n "Checking default packages: `packages'"
    }
    else {
        di _n "Checking specified packages..."
    }

    foreach pkg in `packages' {
        capture which `pkg'
        if _rc != 0 {
            di as error "WARNING: Package `pkg' not installed"
            di "Consider running: just stata-setup"
        }
        else {
            di as result "Package available: `pkg'"
        }
    }

    di "{hline 60}" _n
end

/*==============================================================================
                    INITIALIZATION MESSAGE
==============================================================================*/

// Quiet mode is used by `just stata-script' and by scons builds, where this
// banner is noise. Set `global ipa_quiet "1"' before initializing.
if "${ipa_quiet}" != "1" {
    di _n(2) "{hline 80}"
    di "FUNCTIONS LOADED"
    di "{hline 80}"
    di "Available functions:"
    di "  verify_keys varlist [, signame()] - Verify unique identifiers"
    di "  data_quality_report name          - Comprehensive data quality check"
    di "  standard_regression ...           - Standardized regression output"
    di "  dir_exists path                   - r(exists) = 1 if folder exists"
    di "  make_dir path                     - Create a folder and its parents"
    di "  validate_paths                    - Report on folder structure"
    di "  validate_pipeline                 - Check pipeline dependencies"
    di _n "Usage: Call these functions in your analysis scripts"
    di `"Example: verify_keys id, signame("${round}_livestock")"'
    di "{hline 80}" _n
}
