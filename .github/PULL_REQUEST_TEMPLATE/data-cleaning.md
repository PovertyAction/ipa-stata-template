<!-- pr-type: data-cleaning -->
<!--
TEMPLATE: Data cleaning and wrangling. Use for import, cleaning, recoding, merges,
appends, reshapes, and variable construction.

Text inside these comment markers is guidance and stays hidden in the posted PR.
Never paste survey data, respondent names, IDs, phone numbers, or GPS coordinates here.
Full guide: .github/CONTRIBUTING.md
-->

## Summary

<!-- One to three lines: what this PR changes. -->

Closes #

## Why

<!-- One or two lines: the problem or request behind this change. -->

## How It Was Tested

- Command run: <!-- e.g., just stata-run, or just stata-script 01_data_cleaning --> <!-- lang: stata -->
- Data used: <!-- sample | synthetic | project data. Describe it; do not paste it. -->
- Log checked for errors: <!-- e.g., yes, grep "r(" logs/*.log found no errors --> <!-- lang: stata -->
- Result: <!-- one line -->

## Data Safety

- [ ] No data files committed (synthetic sample files in `data/raw/sample_*` excepted)
- [ ] No personal identifiers in code, comments, logs, or this description
- [ ] Raw data not modified; any corrections happen in code

## Data Changes

<!-- Datasets are gitignored, so describe each one this PR creates or changes. Repeat the block per dataset. -->

- Dataset: <!-- e.g., data/clean/baseline_clean.dta -->
- Produced by: <!-- e.g., do_files/01_data_cleaning.do -->
- Unit of observation: <!-- what one row is, e.g., household x survey round -->
- Key variables: <!-- e.g., hhid round -->
- Observations: <!-- N in -> N out, and the reason for any change -->
- Variables added, renamed, or dropped: <!-- none | list; old -> new for renames -->
- Cleaning decisions to review: <!-- e.g., top-coded income at p99; recoded "other" responses -->

## Checks

- [ ] `verify_keys` passes on each output dataset <!-- lang: stata -->
- [ ] `datasignature` reset, and downstream `datasignature confirm` calls still pass <!-- lang: stata -->
- [ ] Every random step (sampling, assignment, `runiform()`) has a `set seed` before it, and sorts with ties use a unique key or `sort, stable` <!-- lang: stata -->
- [ ] Extended missing values (`.d .r .n .o .s`) applied where relevant <!-- lang: stata -->
- [ ] New variables have variable labels, and value labels where relevant
- [ ] Full pipeline runs end to end (`just stata-run`) <!-- lang: stata -->
- [ ] Stata linter run on changed do-files (`just lint-stata-file <file>`); CI does not run it <!-- lang: stata -->
- [ ] Pre-commit hooks pass (`pre-commit run --all-files`)

## For Reviewers

**Human reviewer:** check that each cleaning decision is justified and documented, that changes in N are explained, and that the unit of observation and keys match what later scripts expect.

**AI reviewer:** run the review lanes in `.github/CONTRIBUTING.md` (section "AI review lanes"). <!-- AI: for this PR type run lanes 1 to 6 (in parallel subagents if the tool supports them); lane 3 (data integrity) is the priority. Report each finding as path:line with a severity tag from the legend. -->

## Notes

<!-- Optional: open questions, follow-up work, or anything the reviewer should know. -->
