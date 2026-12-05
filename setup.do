/*==============================================================================
SETUP.DO - One-time Project Setup
================================================================================

Purpose:     Bootstrap the project environment
Description: Run this once to install setroot and project packages

Usage:
  - Open Stata from any directory
  - do "path/to/project/setup.do"

==============================================================================*/

version 17
clear all

* If Stata was started in this folder, profile.do has already run
* scripts/_init.do, which isolates the ado path to the project's own ado/
* folder. That hides the user's PLUS directory, and `ssc install' needs it.
* _init.do records where PLUS pointed beforehand, so restore it here.
if "${ipa_orig_plus}" != "" {
    display as text "Restoring the default package directory for installation"
    sysdir set PLUS "${ipa_orig_plus}"
    adopath ++ PLUS
}

* Find the project root: the folder holding the .here marker, walking up from
* the working directory. Plain Stata on purpose, because setroot is installed
* further down and may not exist yet the first time this file is run.
local p "`c(pwd)'"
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
    display as error "No .here file found above `c(pwd)'."
    display as error "cd into the project folder and run this file again."
    exit 601
}

* Resolve the ".." steps and use "/" (a backslash is Stata's macro escape)
qui cd "`p'"
global project_path = subinstr("`c(pwd)'", "\", "/", .)

* Start logging in the project's logs/ folder. The path is absolute on purpose:
* a relative "logs/" would create a logs folder next to whatever directory
* Stata happened to be started in.
local script_name = "setup"
capture mkdir "${project_path}/logs"
log using "${project_path}/logs/`script_name'.log", replace text name(`script_name')

display as text "{hline 60}"
display as text "PROJECT SETUP"
display as text "{hline 60}"

* Install setroot to user's PLUS directory (one-time)
* setroot is needed to find project root from any directory
capture which setroot
if _rc != 0 {
    display "Installing setroot..."
    ssc install setroot
}
else {
    display as result "setroot already installed"
}
* ietoolkit is installed TWICE, on purpose:
*   - here, into the user's own PLUS directory, so that _init.do can find
*     ieboilstart on the very first run, before the project's ado/ folder has
*     anything in it;
*   - and into the project's ado/ folder, because it is listed in
*     .config/stata/stata_requirements.txt and installed by the block below.
*     That is the copy every later run uses, since _init.do isolates the ado
*     path to the project.
capture which ietoolkit
if _rc != 0 {
    display "Installing ietoolkit..."
    capture ssc install ietoolkit
    if _rc != 0 {
        display as error "ERROR: ietoolkit installation failed"
        display as error "Please check your internet connection and try again"
        display as error "Or install manually: ssc install ietoolkit"
        exit 601
    }
}
else {
    display as result "ietoolkit already installed"
}

* Find project root using setroot
setroot
global project_path "$root"

display as text "Project root: ${project_path}"

* Install all project packages to local ado/
display _n "Installing project packages..."
include "${project_path}/.config/stata/install_packages.do"

display _n(2) "{hline 60}"
display as result "Setup complete!"
display as text "{hline 60}"
display as text "First change into the project folder (the do-files expect it):"
display as text `"  cd "${project_path}""'
display as text ""
display as text "Run the whole project:"
display as text `"  do "${project_path}/scripts/run.do""'
display as text ""
display as text "Run one pipeline on its own:"
display as text `"  do "${project_path}/scripts/00_cleaning/00_master_cleaning.do""'
display as text `"  do "${project_path}/scripts/01_construct/00_master_construct.do""'
display as text `"  do "${project_path}/scripts/02_analysis/00_master_analysis.do""'
display as text ""
display as text "Run a single file (path relative to scripts/, no .do):"
display as text `"  do "${project_path}/scripts/run.do" 00_cleaning/01_baseline/03_income"'
display as text ""
display as text "Restart Stata before running the pipeline, so that the project's"
display as text "own package folder is the one in use."
display as text "{hline 60}"

* Close log
log close `script_name'
