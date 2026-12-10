<!-- pr-type: analysis -->
<!--
TEMPLATE: Data analysis. Use for descriptive statistics, estimation, robustness checks,
tables, and figures.

Text inside these comment markers is guidance and stays hidden in the posted PR.
Never paste survey data, respondent names, IDs, phone numbers, or GPS coordinates here.
Writing guide: .github/PR_GUIDELINES.md | Review guide: .github/CONTRIBUTING.md
-->

## Summary

<!-- Plain language, one to three lines: what changes for someone using this project. Avoid jargon. -->

Closes #

## Why

<!-- One or two lines: the research question or request behind this change. -->

## How to Test

<!--
Plain language. Numbered steps a reviewer can follow, one action each, with what to look at.
The follow-up report (.github/PR_FOLLOWUP_TEMPLATE.md) refers to these step numbers.
Mark steps that need project data with "(needs project data)".
-->

Author ran:
<!-- commands, data used (sample | synthetic | project), and whether logs were checked for Stata error codes (command in .github/CONTRIBUTING.md) -->
<!-- lang: stata -->

1. <!-- e.g., Run `just stata-script 04_main_analysis` -->
   Expected:
   <!-- e.g., the log ends with no errors and outputs/tables/main_results.tex is regenerated -->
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
- [ ] No personal identifiers in code, comments, logs, outputs, or this description
- [ ] Raw data not modified; any corrections happen in code

## Outputs

<!--
Outputs are gitignored, so list every table or figure this PR creates or changes,
after regenerating them from a clean run. One row per output.
Key takeaway: one line on what the reader should see (e.g., "treatment raises savings by 0.2 SD; robust to district fixed effects").
-->

  | Output path       | Produced by | Key takeaway | Changed vs main           |
  | :---------------- | :---------- | :----------- | :------------------------ |
  | `outputs/tables/` | `do_files/` |              | new / changed / unchanged |

- Input dataset: <!-- e.g., data/final/analysis_data.dta -->
- Estimation sample: <!-- N and how it is defined -->
- Specification changes:
  <!-- none | e.g., added district fixed effects; standard errors clustered by village -->

## Implementation Notes

<!--
For AI agents and technical reviewers. One line per changed file: what changed and why.
Add any choice that is not obvious from the code. Technical terms are fine here.
-->

- `path/to/file`:

## Checks

- [ ] Outputs regenerated from a clean run (delete the contents of `outputs/`, or run
  `just stata-clean` if you use scons, then `just stata-run`) <!-- lang: stata -->
- [ ] Every output in the table is written by code in this repository, under `outputs/`
- [ ] Every random step (bootstrap, permutation, simulation, `runiform()`) has a
  `set seed` before it, and sorts with ties use a unique key or `sort, stable`
  <!-- lang: stata -->
- [ ] Tables and figures have titles, labels, and notes (sample, standard errors)
- [ ] Stata linter run on changed do-files (`just lint-stata-file <file>`); CI does not
  run it <!-- lang: stata -->
- [ ] Pre-commit hooks pass (`pre-commit run --all-files`)

## For Reviewers

**Human reviewer:** check that the specifications answer the research question (and
match the pre-analysis plan, if any), that each key takeaway follows from the numbers,
and that the estimation sample is the intended one.

**AI reviewer:** run the review lanes in `.github/CONTRIBUTING.md` (section "AI review
lanes").
<!-- AI: for this PR type run lanes 1 to 6 (in parallel subagents if the tool supports them); lane 4 (outputs) is the priority. Report each finding as path:line with a severity tag from the legend. -->

## Notes

<!-- Optional: open questions, follow-up work, or anything the reviewer should know. -->
