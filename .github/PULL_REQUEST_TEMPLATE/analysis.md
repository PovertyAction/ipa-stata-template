<!-- pr-type: analysis -->
<!--
TEMPLATE: Data analysis. Use for descriptive statistics, estimation, robustness checks,
tables, and figures.

Text inside these comment markers is guidance and stays hidden in the posted PR.
Never paste survey data, respondent names, IDs, phone numbers, or GPS coordinates here.
Full guide: .github/CONTRIBUTING.md
-->

## Summary

<!-- One to three lines: what this PR changes. -->

Closes #

## Why

<!-- One or two lines: the research question or request behind this change. -->

## How It Was Tested

- Command run: <!-- e.g., just stata-run, or just stata-script 04_main_analysis --> <!-- lang: stata -->
- Data used: <!-- sample | synthetic | project data. Describe it; do not paste it. -->
- Log checked for errors: <!-- e.g., yes, grep "r(" logs/*.log found no errors --> <!-- lang: stata -->
- Result: <!-- one line -->

## Data Safety

- [ ] No data files committed (synthetic sample files in `data/raw/sample_*` excepted)
- [ ] No personal identifiers in code, comments, logs, outputs, or this description
- [ ] Raw data not modified; any corrections happen in code

## Outputs

<!--
Outputs are gitignored, so list every table or figure this PR creates or changes,
after regenerating them from a clean run. One row per output.
Key takeaway: one line on what the reader should see (e.g., "treatment raises savings by 0.2 SD; robust to district fixed effects").
-->

| Output path | Produced by | Key takeaway | Changed vs main |
| :-- | :-- | :-- | :-- |
| `outputs/tables/` | `do_files/` | | new / changed / unchanged |

- Input dataset: <!-- e.g., data/final/analysis.dta -->
- Estimation sample: <!-- N and how it is defined -->
- Specification changes: <!-- none | e.g., added district fixed effects; standard errors clustered by village -->

## Checks

- [ ] Outputs regenerated from a clean run (`just stata-clean`, then `just stata-run`) <!-- lang: stata -->
- [ ] Every output in the table is written by code in this repository, under `outputs/`
- [ ] Every random step (bootstrap, permutation, simulation, `runiform()`) has a `set seed` before it, and sorts with ties use a unique key or `sort, stable` <!-- lang: stata -->
- [ ] Tables and figures have titles, labels, and notes (sample, standard errors)
- [ ] Stata linter run on changed do-files (`just lint-stata-file <file>`); CI does not run it <!-- lang: stata -->
- [ ] Pre-commit hooks pass (`pre-commit run --all-files`)

## For Reviewers

**Human reviewer:** check that the specifications answer the research question (and match the pre-analysis plan, if any), that each key takeaway follows from the numbers, and that the estimation sample is the intended one.

**AI reviewer:** run the review lanes in `.github/CONTRIBUTING.md` (section "AI review lanes"). <!-- AI: for this PR type run lanes 1 to 6 (in parallel subagents if the tool supports them); lane 4 (outputs) is the priority. Report each finding as path:line with a severity tag from the legend. -->

## Notes

<!-- Optional: screenshots of key figures (no identifying data), open questions, or follow-up work. -->
