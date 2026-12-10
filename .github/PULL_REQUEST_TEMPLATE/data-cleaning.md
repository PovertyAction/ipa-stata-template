<!-- pr-type: data-cleaning -->
<!--
TEMPLATE: Data cleaning and wrangling. Use for import, cleaning, recoding, merges,
appends, reshapes, and variable construction.

Text inside these comment markers is guidance and stays hidden in the posted PR.
Never paste survey data, respondent names, IDs, phone numbers, or GPS coordinates here.
Writing guide: .github/PR_GUIDELINES.md | Review guide: .github/CONTRIBUTING.md
-->

## Summary

<!-- Plain language, one to three lines: what changes for someone using this project. Avoid jargon. -->

Closes #

## Why

<!-- One or two lines: the problem or request behind this change. -->

## How to Test

<!--
Plain language. Numbered steps a reviewer can follow, one action each, with what to look at.
The follow-up report (.github/PR_FOLLOWUP_TEMPLATE.md) refers to these step numbers.
Mark steps that need project data with "(needs project data)".
-->

Author ran:
<!-- commands, data used (sample | synthetic | project), and whether logs were checked for Stata error codes (command in .github/CONTRIBUTING.md) -->
<!-- lang: stata -->

1. <!-- e.g., Run `just stata-script 01_data_cleaning` -->
   Expected:
   <!-- e.g., the log ends with no errors and reports the same number of households as the raw file -->
   <!-- lang: stata -->
2. <!-- next step -->
   Expected:

## Screenshots

<!--
Optional. Before/after images for changes to figures, reports, or anything visual.
Delete this section if it does not apply. Never include images that show survey data
or personal identifiers.
-->

## Data Safety

- [ ] No data files committed (synthetic sample files excepted)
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
- Cleaning decisions to review:
  <!-- e.g., top-coded income at p99; recoded "other" responses -->

## Implementation Notes

<!--
For AI agents and technical reviewers. One line per changed file: what changed and why.
Add any choice that is not obvious from the code. Technical terms are fine here.
-->

- `path/to/file`:

## Checks

- [ ] `verify_keys` passes on each output dataset <!-- lang: stata -->
- [ ] `datasignature` reset, and downstream `datasignature confirm` calls still pass
  <!-- lang: stata -->
- [ ] Every random step (sampling, assignment, `runiform()`) has a `set seed` before it,
  and sorts with ties use a unique key or `sort, stable` <!-- lang: stata -->
- [ ] Extended missing values (`.d .r .n .o .s`) applied where relevant
  <!-- lang: stata -->
- [ ] New variables have variable labels, and value labels where relevant
- [ ] Full pipeline runs end to end (`just stata-run`) <!-- lang: stata -->
- [ ] Stata linter run on changed do-files (`just lint-stata-file <file>`); CI does not
  run it <!-- lang: stata -->
- [ ] Pre-commit hooks pass (`pre-commit run --all-files`)

## For Reviewers

**Human reviewer:** check that each cleaning decision is justified and documented, that
changes in N are explained, and that the unit of observation and keys match what later
scripts expect.

**AI reviewer:** run the review lanes in `.github/CONTRIBUTING.md` (section "AI review
lanes").
<!-- AI: for this PR type run lanes 1 to 6 (in parallel subagents if the tool supports them); lane 3 (data integrity) is the priority. Report each finding as path:line with a severity tag from the legend. -->

## Notes

<!-- Optional: open questions, follow-up work, or anything the reviewer should know. -->
