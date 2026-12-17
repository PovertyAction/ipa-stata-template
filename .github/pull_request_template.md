<!-- pr-type: fix-maintenance -->
<!--
TEMPLATE: Code fix / maintenance (default). Use for bug fixes, refactors, tooling,
dependencies, and documentation.

Other templates for this repository (for example, data cleaning or analysis) are listed
in .github/CONTRIBUTING.md, section "Choose a PR Template". To switch, before filling this in:
  - Add ?template=<file>.md to the end of the PR URL, or
  - Run: gh pr create --template <file>.md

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
<!-- commands, data used (sample | synthetic | project), and whether logs or output were checked for errors -->

1. <!-- e.g., Run the script you changed, then the full pipeline -->
   Expected:
   <!-- e.g., the run ends with no errors and the changed table has the new column -->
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

## Behavior Change

- What was broken or is changing:
  <!-- symptom, e.g., the script stops with an error at the merge step -->
- Downstream scripts or outputs affected: <!-- none | list paths -->
- Renamed variables, datasets, or output paths: <!-- none | old -> new -->

## Implementation Notes

<!--
For AI agents and technical reviewers. One line per changed file: what changed and why.
Add any choice that is not obvious from the code. Technical terms are fine here.
-->

- `path/to/file`:

## Checks

- [ ] Full pipeline or test suite runs end to end
- [ ] Linter run on changed files
- [ ] All checks pass (commands in `.github/CONTRIBUTING.md`, section "Before Requesting
  Review")
- [ ] New dependencies declared in the project's requirements file, or none added
- [ ] Documentation updated (README, `docs/`, code comments), or not needed

## For Reviewers

**Human reviewer:** confirm the change fixes the cause rather than masking the symptom,
that nothing downstream breaks silently, and that the PR is limited to what it says.

**AI reviewer:** run the review lanes in `.github/CONTRIBUTING.md` (section "AI review
lanes").
<!-- AI: for this PR type run lanes 1, 2, 5, 6, and 7 (in parallel subagents if the tool supports them); add lanes 3 and 4 if the diff touches data or outputs. Report each finding as path:line with a severity tag from the legend. -->

## Notes

<!-- Optional: open questions, follow-up work, or anything the reviewer should know. -->
