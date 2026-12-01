<!-- pr-type: programs -->
<!--
TEMPLATE: Programs and helpers. Use for new or changed reusable programs
(do_files/functions.do) and for adding third-party Stata packages.

Text inside these comment markers is guidance and stays hidden in the posted PR.
Never paste survey data, respondent names, IDs, phone numbers, or GPS coordinates here.
Full guide: .github/CONTRIBUTING.md
-->

## Summary

<!-- One to three lines: what this PR changes. -->

Closes #

## Why

<!-- One or two lines: the need behind this program, e.g., the same check repeated in three do-files. -->

## How It Was Tested

- Command run: <!-- e.g., just stata-run, or the example call in the program header --> <!-- lang: stata -->
- Data used: <!-- sample | synthetic | project data. Describe it; do not paste it. -->
- Log checked for errors: <!-- e.g., yes, grep "r(" logs/*.log found no errors --> <!-- lang: stata -->
- Result: <!-- one line -->

## Data Safety

- [ ] No data files committed (synthetic sample files in `data/raw/sample_*` excepted)
- [ ] No personal identifiers in code, comments, logs, or this description
- [ ] Raw data not modified; any corrections happen in code

## Program Changes

<!-- Repeat the first five lines for each program added or changed. -->

- Program and file: <!-- e.g., verify_keys in do_files/functions.do -->
- Purpose: <!-- one line -->
- Syntax: <!-- e.g., verify_keys varlist [, nosignature] --> <!-- lang: stata -->
- Returns and side effects: <!-- r() or e() results, files written, globals read --> <!-- lang: stata -->
- Callers: <!-- do-files that call it, from grep -rn "<program>" do_files/ -->
- Breaking change: <!-- none | what changes for existing callers -->
- New third-party packages: <!-- none | name and minimum version -->

## Checks

- [ ] Each program has `capture program drop` before `program define`, parses input with `syntax`, and uses `tempvar` / `tempfile` instead of fixed names <!-- lang: stata -->
- [ ] Header comment gives purpose, syntax, and an example call, as in `do_files/functions.do`
- [ ] Example call run on sample data, and bad input stops with a clear error message
- [ ] All callers updated, and the full pipeline runs end to end (`just stata-run`) <!-- lang: stata -->
- [ ] New packages listed in `.config/stata/stata_requirements.txt` and installed with `just stata-setup`, not copied into `ado/` <!-- lang: stata -->
- [ ] Stata linter run on changed do-files (`just lint-stata-file <file>`); CI does not run it <!-- lang: stata -->
- [ ] Pre-commit hooks pass (`pre-commit run --all-files`)

## For Reviewers

**Human reviewer:** check that the program is worth abstracting (used in more than one place), that its name and syntax say what it does, and that existing callers keep working.

**AI reviewer:** run the review lanes in `.github/CONTRIBUTING.md` (section "AI review lanes"). <!-- AI: for this PR type run lanes 1, 2, 5, 6, and 7 (in parallel subagents if the tool supports them); lane 7 (downstream impact) is the priority. Report each finding as path:line with a severity tag from the legend. -->

## Notes

<!-- Optional: open questions, follow-up work, or anything the reviewer should know. -->
