<!-- pr-type: fix-maintenance -->
<!--
TEMPLATE: Code fix / maintenance (default). Use for bug fixes, refactors, tooling,
dependencies, and documentation.

Data cleaning, analysis, or programs work? Switch template before filling this in:
  - Add ?template=data-cleaning.md, ?template=analysis.md, or ?template=programs.md to the end of the PR URL, or
  - Run: gh pr create --template data-cleaning.md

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

Author ran: <!-- commands, data used (sample | synthetic | project), and whether logs were checked for Stata error codes (command in .github/CONTRIBUTING.md) --> <!-- lang: stata -->

1. <!-- e.g., Run `just stata-script 03_descriptive_analysis` --> <!-- lang: stata -->
   Expected: <!-- e.g., the log ends with no errors and the table in outputs/tables/ has the new column -->
2. <!-- next step -->
   Expected:

## Data Safety

- [ ] No data files committed (synthetic sample files in `data/raw/sample_*` excepted)
- [ ] No personal identifiers in code, comments, logs, or this description
- [ ] Raw data not modified; any corrections happen in code

## Behavior Change

- What was broken or is changing: <!-- symptom, e.g., r(111) error in 03_descriptive_analysis.do -->
- Downstream scripts or outputs affected: <!-- none | list paths -->
- Renamed variables, datasets, or output paths: <!-- none | old -> new -->

## Implementation Notes

<!--
For AI agents and technical reviewers. One line per changed file: what changed and why.
Add any choice that is not obvious from the code. Technical terms are fine here.
-->

- `path/to/file`:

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
