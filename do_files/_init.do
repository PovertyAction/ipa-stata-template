/*==============================================================================
SESSION INITIALIZATION
================================================================================

Purpose:     The single source of truth for setting up a Stata session for this
             project: find the project root, apply Stata settings, isolate the
             ado path, define every global path, work out which survey rounds
             exist, and load the shared functions.

             The PROJECT SETTINGS block below is the only part of this file a
             project team edits. Everything else is machinery.

Inputs:      do_files/00_cleaning/<round folders>   (which rounds exist)
             config.do   (machine data paths, optional, gitignored)
Outputs:     none (defines global macros and loads programs)

Usage:
  Every do-file starts with the bootstrap block that runs this file. You can
  also run it on its own and then write your own code on top:

      cd "C:/path/to/ipa-stata-template"
      do "do_files/_init.do"
      use "${data_final}/analysis_data.dta", clear

  Quiet mode (less output):   global ipa_quiet "1"   before running.
  Force setup to run again:   macro drop ipa_init

Notes:       - Safe to run twice: after the first run it returns immediately.
             - It does NOT open a log. Masters own logs, so this file is safe
               to call from profile.do at every Stata start.
             - It does NOT set `version` for the caller: Stata restores the
               version setting when a do-file ends, so each do-file carries
               its own version line.

==============================================================================*/

args ipa_root_arg    // project root, passed by the bootstrap block (optional)

// Bump this when you edit this file; open sessions will then re-initialize.
local INIT_VERSION "2026-12-03c"

/*==============================================================================
                    ALREADY INITIALIZED?
==============================================================================*/

// A plain `exit' in a do-file returns to the caller; it does not stop the
// master that called us. (The `exit 601' below is different: it raises an
// error on purpose, so that a broken setup stops the pipeline.)
if "${ipa_init}" == "`INIT_VERSION'" {
    exit
}

/*==============================================================================
                    CLEAN SLATE
==============================================================================*/

clear all
capture log close _all
set more off

// Drop this project's own globals, so that re-initializing starts clean and a
// stale value (an old ${round}, say) cannot survive into the new run.
//
// We deliberately do NOT use `macro drop _all'. It drops LOCAL macros as well
// as global ones, including the locals this very file is using, and it would
// also wipe globals belonging to the user's own session -- this file runs from
// profile.do every time Stata starts in the project folder.
// ${ipa_quiet} is kept on purpose: the caller sets it before calling us.
capture macro drop project_path data_root data_raw data_clean data_final data_temp
capture macro drop scripts cleaning construct analysis outputs logs tables figures
capture macro drop rounds round round_folders skipped_rounds id seed stata_version ipa_init

/*==============================================================================
                    FIND THE PROJECT ROOT
==============================================================================*/

// Walk up from the working directory looking for the .here marker.
//
// This deliberately uses plain Stata rather than setroot. setroot is an SSC
// package that may not be installed yet (setup.do installs it), and its
// default search list includes README.md, LICENSE and pyproject.toml, so
// running a do-file from a subfolder that happens to contain a README.md
// makes setroot report that subfolder as the project root.

local p "`ipa_root_arg'"
if "`p'" == "" local p "`c(pwd)'"

local found 0
forvalues i = 1/10 {
    capture confirm file "`p'/.here"
    if _rc == 0 {
        local found 1
        continue, break
    }
    local p "`p'/.."
}

if `found' == 0 {
    di as error _n "{hline 78}"
    di as error "Could not find the project root (no .here file above this folder)."
    di as error "{hline 78}"
    di as text  "Current folder: `c(pwd)'"
    di as text  _n "In Stata, change into the project folder first:"
    di as text  `"    cd "C:/path/to/ipa-stata-template""'
    di as text  `"    do "do_files/_init.do""'
    di as text  _n "Or run from a terminal in the project folder:"
    di as text  "    just stata-run"
    di as error "{hline 78}"
    exit 601
}

// Resolve the ".." segments and normalise separators. A backslash is Stata's
// macro escape character, so a Windows path stored in a global must use "/".
qui cd "`p'"
global project_path = subinstr("`c(pwd)'", "\", "/", .)

// Stay in the project root: relative paths, Stata's automatic batch log and
// statacons all behave predictably from here.

/*==============================================================================
                    PROJECT SETTINGS  --  EDIT THESE, AND ONLY THESE
================================================================================

  Everything else about this study is read from the folder tree, not declared
  here. Which survey rounds exist is read from the folders under
  do_files/00_cleaning/, and which topics are cleaned is read from the do-files
  inside each of those folders. There is no list to keep in step with them.

==============================================================================*/

// The identifier present in every raw file and in every module dataset.
// Modules merge on this, so it must be unique and never missing.
global id "id"

// Seed for any command that uses randomness (from random.org).
global seed "123456789"

// Stata version the project targets. Must be one ieboilstart accepts.
global stata_version "17.0"

/*============================================================================*/

/*==============================================================================
                    STATA SETTINGS AND ADO PATH ISOLATION
==============================================================================*/

// ieboilstart harmonises settings across machines and, with adopath(, strict),
// points PLUS at the project's own ado/ folder so that only packages committed
// with the project are visible. That is what makes a run reproducible.
//
// Remember where PLUS pointed before we isolate the ado path. Isolation hides
// the user's own package directory for the rest of the session, which stops
// `ssc install' working, so setup.do restores this before installing anything.
if "${ipa_orig_plus}" == "" {
    global ipa_orig_plus "`c(sysdir_plus)'"
}

// Put the project's own ado/ folder on the path FIRST, so that ieboilstart is
// found there rather than in whatever the user happens to have installed. The
// project ships its own copy (see .config/stata/stata_requirements.txt); if we
// looked it up before doing this, we would be depending on a package that the
// isolation we are about to apply then makes invisible.
adopath ++ "${project_path}/ado"

// ieboilstart returns the version command in r(version); it must be executed
// on the very next line, or r() is cleared by the following command. The
// previous version of this template never ran it, so the version was never set.
capture which ieboilstart
if _rc == 0 {
    ieboilstart, versionnumber(${stata_version}) ///
        adopath("${project_path}/ado", strict)
    `r(version)'
}
else {
    di as error "ietoolkit is not installed. Run: just stata-setup"
    di as text  "Using manual settings for this session."
    version 17
    set varabbrev off
    set type double
    capture set maxvar 32767    // not allowed on Stata/BE; harmless there
    adopath ++ "${project_path}/ado"
}

/*==============================================================================
                    MACHINE-SPECIFIC CONFIGURATION
==============================================================================*/

// config.do is gitignored and sets data_root when data lives outside the repo.
// It runs after the PROJECT SETTINGS block so a user can override anything.
capture confirm file "${project_path}/config.do"
if _rc == 0 {
    if "${ipa_quiet}" != "1" di as text "Loading configuration from config.do"
    do "${project_path}/config.do"
}

/*==============================================================================
                    PATHS
==============================================================================*/

// Data may live outside the project; code and outputs never do.
if "${data_root}"  == "" global data_root  "${project_path}/data"
if "${data_raw}"   == "" global data_raw   "${data_root}/raw"
if "${data_clean}" == "" global data_clean "${data_root}/clean"
if "${data_final}" == "" global data_final "${data_root}/final"
if "${data_temp}"  == "" global data_temp  "${data_root}/temp"

global scripts   "${project_path}/do_files"
global cleaning  "${scripts}/00_cleaning"
global construct "${scripts}/01_construct"
global analysis  "${scripts}/02_analysis"

global outputs "${project_path}/outputs"
global logs    "${project_path}/logs"
global tables  "${outputs}/tables"
global figures "${outputs}/figures"

/*==============================================================================
                    SURVEY ROUNDS
================================================================================

  The rounds ARE the folders under do_files/00_cleaning/. One folder per round,
  named NN_<roundname>:

      do_files/00_cleaning/01_baseline/   ->  round "baseline"
      do_files/00_cleaning/02_endline/    ->  round "endline"

  The two-digit prefix puts the rounds in survey order and is then stripped, so
  it never reaches the data: round "baseline" writes data/clean/baseline/.
  Nothing lists the rounds anywhere; the folders are the list.

  Two globals come out of this, lined up position by position:

      ${rounds}         baseline     endline
      ${round_folders}  01_baseline  02_endline

  A round whose raw data folder (data/raw/<round>/) is missing or empty is
  SKIPPED, with a notice, and listed in ${skipped_rounds}. That lets a template
  or a study keep placeholder folders for rounds that have not been collected
  yet. Add the raw files and the round is picked up on the next fresh start
  (run `macro drop ipa_init' first if Stata is already open).

==============================================================================*/

// respectcase is not cosmetic. On Windows, `: dir' converts every name it
// returns to lowercase unless you ask for it (help macro: "without the
// respectcase option, all filenames would be converted to lowercase").
// Without it, a folder named 01_Baseline is round "baseline" here and round
// "Baseline" on macOS or Linux: the same code writing to two different places
// depending on the machine. The option is ignored outside Windows.
local found : dir "${cleaning}" dirs "*", respectcase

// `: dir' makes no promise about the order it returns names in. Windows hands
// them back sorted; other filesystems need not. Sort explicitly, or the round
// order -- and with it the panel's round numbering -- varies by machine.
local found : list sort found

local folders  ""
local names    ""
local prefixes ""

foreach d of local found {

    // Hidden folders are tooling, never rounds.
    if substr("`d'", 1, 1) == "." continue

    // A leading underscore parks a folder outside the pipeline. Say so out
    // loud: a round that quietly vanished from the panel because someone
    // renamed its folder is an expensive thing to discover late.
    if substr("`d'", 1, 1) == "_" {
        if "${ipa_quiet}" != "1" {
            di as text "Skipping ${cleaning}/`d' (leading underscore)"
        }
        continue
    }

    if !regexm("`d'", "^[0-9][0-9]_[A-Za-z0-9_]+$") {
        di as error _n "{hline 78}"
        di as error "Not a usable round folder: ${cleaning}/`d'"
        di as error "{hline 78}"
        di as text  "Round folders must be named NN_<roundname>, for example"
        di as text  "01_baseline: exactly two digits, then one underscore, then"
        di as text  "letters, digits and underscores only. No spaces, no"
        di as text  "hyphens, no dots."
        di as text  _n "Two digits, not one: with 1_baseline and 10_endline the"
        di as text  "rounds sort into the wrong order and nothing complains."
        di as text  _n "Rename it, move it out of do_files/00_cleaning/, or put"
        di as text  "an underscore in front of it to park it."
        di as error "{hline 78}"
        exit 198
    }

    local pfx  = substr("`d'", 1, 2)
    local name = strlower(substr("`d'", 4, .))

    if `: list pfx in prefixes' {
        di as error "Two round folders share the prefix `pfx'_:`folders' `d'"
        di as error "The prefix sets the survey order, so it must be unique."
        exit 198
    }
    if `: list name in names' {
        di as error "Two round folders both mean round `name':`folders' `d'"
        di as error "They would write to the same data/clean/`name'/ folder."
        exit 198
    }

    local folders  "`folders' `d'"
    local names    "`names' `name'"
    local prefixes "`prefixes' `pfx'"
}

// Skip rounds that have no raw data yet. A hidden file such as .gitkeep does
// not count as data.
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

// If NO round has data (a fresh copy of the template, say), skip nothing, so
// that the pipeline's own input check names the missing files.
if "`active_names'" == "" {
    local active_names   "`names'"
    local active_folders "`folders'"
    local skipped        ""
}

global rounds         : list clean active_names
global round_folders  : list clean active_folders
global skipped_rounds : list clean skipped

if "${skipped_rounds}" != "" & "${ipa_quiet}" != "1" {
    foreach n of global skipped_rounds {
        di as text "Skipping round `n': no raw data in ${data_raw}/`n'/"
    }
}

if "${rounds}" == "" {
    di as error _n "No round folders found in ${cleaning}."
    di as text  "Every study has at least one. Create do_files/00_cleaning/01_baseline/"
    di as text  "even if the study has no follow-up rounds."
    exit 601
}

// ${round} is the contract between the cleaning master and the files it runs.
// Default to the first round, so a single file run on its own still knows
// which round it belongs to.
//
// There is deliberately no IPA_ROUND environment variable here. scons runs
// cleaning files directly and passes the round as a do-file argument instead,
// because pystatacons never hands its environment to Stata (see SConstruct).
if "${round}" == "" global round : word 1 of ${rounds}

/*==============================================================================
                    REPRODUCIBILITY AND SHARED PROGRAMS
==============================================================================*/

set seed ${seed}
set sortseed ${seed}

do "${scripts}/functions.do"

/*==============================================================================
                    MAKE SURE OUTPUT FOLDERS EXIST
==============================================================================*/

// Silent and idempotent, so it is cheap to run in every session.
foreach d in "${logs}" "${logs}/signatures" "${tables}" "${figures}" ///
             "${data_raw}" "${data_clean}" "${data_final}" "${data_temp}" {
    make_dir "`d'"
}
foreach r of global rounds {
    make_dir "${data_raw}/`r'"
    make_dir "${data_clean}/`r'"
    make_dir "${data_temp}/`r'"
}

/*==============================================================================
                    DONE
==============================================================================*/

// Set the sentinel LAST, so that a failure above never looks like success.
global ipa_init "`INIT_VERSION'"

if "${ipa_quiet}" != "1" {
    di as text _n "{hline 78}"
    di as text "Project : ${project_path}"
    di as text "Data    : ${data_root}"
    di as text "Round   : ${round}   (all rounds: ${rounds})"
    di as text "Stata   : `c(stata_version)'   target version ${stata_version}   seed ${seed}"
    di as text "{hline 78}" _n
}
