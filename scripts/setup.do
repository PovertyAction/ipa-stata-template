/*==============================================================================
SETUP: ENVIRONMENT AND COMPUTER
Purpose: Find the project root, apply Stata settings, isolate the ado path and
         load config.do. Study settings (paths, id, seed, rounds) live in
         globals.do.
==============================================================================*/

args ipa_root_arg    // project root passed by the caller (optional)

// Bump when this file changes so open sessions re-initialize.
local SETUP_VERSION "2026-12-04a"

// Already set up in this session: a plain `exit' returns to the caller.
if "${ipa_setup}" == "`SETUP_VERSION'" exit

/*==============================================================================
CLEAN SLATE
==============================================================================*/

// Drops only this project's globals. `macro drop _all' would also drop locals
// and the user's own globals. ${ipa_quiet} is not dropped: the caller sets it.
clear all
capture log close _all
set more off
capture macro drop project_path data_root data_raw data_clean data_final data_temp
capture macro drop scripts cleaning construct analysis outputs logs tables figures
capture macro drop rounds round round_folders skipped_rounds id seed stata_version
capture macro drop ipa_setup ipa_init

/*==============================================================================
FIND THE PROJECT ROOT
==============================================================================*/

// Walk up from the working directory to the .here marker. Plain Stata on
// purpose: setroot may not be installed yet and can mistake a README.md for
// the root.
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
    di as error "No .here file found above `c(pwd)'. cd into the project folder and rerun."
    exit 601    // error on purpose: stops the pipeline
}

// Resolve ".." and use "/" (a backslash is Stata's macro escape).
qui cd "`p'"
global project_path = subinstr("`c(pwd)'", "\", "/", .)

/*==============================================================================
STATA SETTINGS AND ADO PATH ISOLATION
==============================================================================*/

global stata_version "17.0"

// Remember where PLUS pointed: isolation hides it and breaks `ssc install'
// (the root setup.do restores it).
if "${ipa_orig_plus}" == "" global ipa_orig_plus "`c(sysdir_plus)'"

// Project ado/ first, so ieboilstart comes from the project's own copy.
adopath ++ "${project_path}/ado"

// `r(version)' must run on the line right after ieboilstart or r() is cleared.
capture which ieboilstart
if _rc == 0 {
    ieboilstart, versionnumber(${stata_version}) adopath("${project_path}/ado", strict)
    `r(version)'
}
else {
    di as error "ietoolkit not installed (run: just stata-setup). Using manual settings."
    version 17
    set varabbrev off
    set type double
    capture set maxvar 32767    // not allowed on Stata/BE; harmless there
}

/*==============================================================================
MACHINE-SPECIFIC CONFIG AND SENTINEL
==============================================================================*/

// config.do is gitignored; it runs before globals.do builds the paths.
capture confirm file "${project_path}/config.do"
if _rc == 0 do "${project_path}/config.do"

// Set the sentinel last, so a failure above never looks like success.
global ipa_setup "`SETUP_VERSION'"