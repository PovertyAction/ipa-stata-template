/*==============================================================================
GLOBALS: PROJECT SETTINGS, PATHS AND SURVEY ROUNDS
Purpose: Everything specific to this study: id variable, seed, paths, survey
         rounds and shared functions. A project team edits only the PROJECT
         SETTINGS block; the rest is machinery.
Inputs:  scripts/00_cleaning/<round folders>  (which rounds exist)
Usage:   do "scripts/setup.do", then do "scripts/globals.do" (run.do does both).
         Quiet mode: global ipa_quiet "1".   Force a rebuild: macro drop ipa_init
Notes:   Safe to run twice. Stops with an error if setup.do has not run.
         Does not open a log (masters own logs).
==============================================================================*/

// update when this file changes so open sessions rebuild.
local GLOBALS_VERSION "2026-12-09a"

/*==============================================================================
ALREADY DONE?
==============================================================================*/

if "${ipa_setup}" == "" {
    di as error "Session not set up. Run scripts/setup.do first (or use run.do)."
    exit 601
}

if "${ipa_init}" == "`GLOBALS_VERSION'" exit

// Drop only the globals this file owns. Paths such as ${data_root} are kept:
// config.do may have set them in setup.do.
capture macro drop rounds round round_folders skipped_rounds id seed ipa_init

/*==============================================================================
PROJECT SETTINGS -- EDIT THESE, AND ONLY THESE
==============================================================================*/

// Rounds and cleaning topics are read from the folder tree, not declared here.

// Identifier present in every raw file and module dataset; unique, never missing.
global id "id"

// Seed for any command that uses randomness (from random.org).
global seed "123456789"

/*==============================================================================
PATHS
==============================================================================*/

// Data may live outside the project; code and outputs never do.
if "${data_root}"  == "" global data_root  "${project_path}/data"
if "${data_raw}"   == "" global data_raw   "${data_root}/raw"
if "${data_clean}" == "" global data_clean "${data_root}/clean"
if "${data_final}" == "" global data_final "${data_root}/final"
if "${data_temp}"  == "" global data_temp  "${data_root}/temp"

global scripts   "${project_path}/scripts"
global cleaning  "${scripts}/00_cleaning"
global construct "${scripts}/01_construct"
global analysis  "${scripts}/02_analysis"

global outputs "${project_path}/outputs"
global logs    "${project_path}/logs"
global tables  "${outputs}/tables"
global figures "${outputs}/figures"

// The results warehouse lives here: one tidy dataset of estimates, from which
// tables and figures are derived. See 02_analysis/03_results_warehouse.do.
global results "${outputs}/results"

/*==============================================================================
SURVEY ROUNDS
==============================================================================*/

// The rounds ARE the folders under scripts/00_cleaning/, named NN_<roundname>
// (01_baseline -> round "baseline"). The prefix sets the survey order and is
// stripped, so round "baseline" writes to data/clean/baseline/.
// Results, in matching order: ${rounds} (baseline endline) and ${round_folders}
// (01_baseline 02_endline). A round with no raw data in data/raw/<round>/ is
// skipped and listed in ${skipped_rounds}.

// respectcase: on Windows `: dir' lowercases names otherwise, so 01_Baseline
// would be round "baseline" there and "Baseline" on macOS/Linux.
local found : dir "${cleaning}" dirs "*", respectcase

// `: dir' does not guarantee order; sort, or round order varies by machine.
local found : list sort found

local folders  ""
local names    ""
local prefixes ""

foreach d of local found {

    // Hidden folders are tooling, never rounds.
    if substr("`d'", 1, 1) == "." continue

    // A leading underscore parks a folder outside the pipeline. Say so, so a
    // renamed folder cannot silently drop a round from the panel.
    if substr("`d'", 1, 1) == "_" {
        if "${ipa_quiet}" != "1" di as text "Skipping ${cleaning}/`d' (leading underscore)"
        continue
    }

    if !regexm("`d'", "^[0-9][0-9]_[A-Za-z0-9_]+$") {
        di as error "Bad round folder: ${cleaning}/`d'. Use NN_<roundname>: two digits (so rounds sort in order), an underscore, then letters/digits/underscores. Or start the name with an underscore to park it."
        exit 198
    }

    local pfx  = substr("`d'", 1, 2)
    local name = strlower(substr("`d'", 4, .))

    if `: list pfx in prefixes' {
        di as error "Two round folders share the prefix `pfx'_:`folders' `d'"
        exit 198
    }
    if `: list name in names' {
        di as error "Two round folders both mean round `name':`folders' `d'"
        exit 198
    }

    local folders  "`folders' `d'"
    local names    "`names' `name'"
    local prefixes "`prefixes' `pfx'"
}

// Skip rounds with no raw data yet (a hidden file such as .gitkeep does not count).
local active_names   ""
local active_folders ""
local skipped        ""
local i 0
foreach n of local names {
    local ++i
    local has_data 0
    local raw_files : dir "${data_raw}/`n'" files "*", respectcase
    foreach rf of local raw_files {
        if substr("`rf'", 1, 1) != "." local has_data 1
    }
    if `has_data' {
        local active_names   "`active_names' `n'"
        local active_folders "`active_folders' `: word `i' of `folders''"
    }
    else {
        local skipped "`skipped' `n'"
    }
}

// If NO round has data (a fresh template copy), skip nothing, so the pipeline's
// own input check names the missing files.
if "`active_names'" == "" {
    local active_names   "`names'"
    local active_folders "`folders'"
    local skipped        ""
}

global rounds         : list clean active_names
global round_folders  : list clean active_folders
global skipped_rounds : list clean skipped

if "${skipped_rounds}" != "" & "${ipa_quiet}" != "1" di as text "Skipping rounds with no raw data: ${skipped_rounds}"

if "${rounds}" == "" {
    di as error "No round folders in ${cleaning}. Create at least scripts/00_cleaning/01_baseline/."
    exit 601
}

// ${round} links the cleaning master to the files it runs. Default to the first
// round so a file run on its own still knows its round. No IPA_ROUND environment
// variable: scons passes the round as a do-file argument (see SConstruct).
if "${round}" == "" global round : word 1 of ${rounds}

/*==============================================================================
REPRODUCIBILITY, SHARED PROGRAMS AND OUTPUT FOLDERS
==============================================================================*/

set seed ${seed}
set sortseed ${seed}

do "${scripts}/functions.do"

// Silent and idempotent, so it is cheap to run in every session.
foreach d in "${logs}" "${logs}/signatures" "${tables}" "${figures}" ///
             "${results}" ///
             "${data_raw}" "${data_clean}" "${data_final}" "${data_temp}" {
    make_dir "`d'"
}
foreach r of global rounds {
    make_dir "${data_raw}/`r'"
    make_dir "${data_clean}/`r'"
    make_dir "${data_temp}/`r'"
}

// Set the sentinel last, so a failure above never looks like success.
global ipa_init "`GLOBALS_VERSION'"

if "${ipa_quiet}" != "1" {
    di as text "Project: ${project_path} | Data: ${data_root}"
    di as text "Round: ${round} (all: ${rounds}) | Stata `c(stata_version)' (target ${stata_version}) | seed ${seed}"
}
