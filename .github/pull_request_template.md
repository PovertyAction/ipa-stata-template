<!-- pr-type: fix-maintenance -->
<!--
TEMPLATE: Code fix / maintenance (default). Use for bug fixes, refactors, tooling,
dependencies, and documentation.

Data cleaning or analysis work? Switch template before filling this in:
  - Add ?template=data-cleaning.md or ?template=analysis.md to the end of the PR URL, or
  - Run: gh pr create --template data-cleaning.md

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

- Command run: <!-- e.g., just stata-run, or just stata-script 03_descriptive_analysis --> <!-- lang: stata -->
- Data used: <!-- sample | synthetic | project data. Describe it; do not paste it. -->
- Log checked for errors: <!-- e.g., yes, grep "r(" logs/*.log found no errors --> <!-- lang: stata -->
- Result: <!-- one line -->

## Data Safety

- [ ] No data files committed (synthetic sample files in `data/raw/sample_*` excepted)
- [ ] No personal identifiers in code, comments, logs, or this description
- [ ] Raw data not modified; any corrections happen in code

## Behavior Change

- What was broken or is changing: <!-- symptom, e.g., r(111) error in 03_descriptive_analysis.do -->
- Downstream scripts or outputs affected: <!-- none | list paths -->
- Renamed variables, datasets, or output paths: <!-- none | old -> new -->

## Checks

- [ ] Full pipeline runs end to end (`just stata-run`) <!-- lang: stata -->
- [ ] Stata linter run on changed do-files (`just lint-stata-file <file>`); CI does not run it <!-- lang: stata -->
- [ ] Pre-commit hooks pass (`pre-commit run --all-files`)
- [ ] New packages added to `.config/stata/stata_requirements.txt`, or none added <!-- lang: stata -->
- [ ] Documentation updated (README, `docs/`, code comments), or not needed

## For Reviewers

**Human reviewer:** confirm the change fixes the cause rather than masking the symptom, that nothing downstream breaks silently, and that the PR is limited to what it says.

**AI reviewer:** run the review lanes in `.github/CONTRIBUTING.md` (section "AI review lanes"). <!-- AI: for this PR type run lanes 1, 2, 5, 6, and 7 (in parallel subagents if the tool supports them); add lanes 3 and 4 if the diff touches data or outputs. Report each finding as path:line with a severity tag from the legend. -->

## Notes

<!-- Optional: open questions, follow-up work, or anything the reviewer should know. -->
