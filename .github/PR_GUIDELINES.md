# Writing a Pull Request Description

This guide explains how to fill in the pull request (PR) templates. It is written for PR
authors and for AI agents that draft PRs from a diff, since most PR descriptions in this
repository start as an AI draft. How to review a PR is covered in
[CONTRIBUTING.md](CONTRIBUTING.md).

## Choose the Template

Pick the template from what the PR changes. The paths below follow this template's
layout; adjust them to the project's own scripts.

  | The PR mainly changes                                                                                                                                                                | Template                             |
  | :----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :----------------------------------- |
  | Import, cleaning, merges, reshapes, or variable construction (for example `do_files/01_data_cleaning.do`, `do_files/02*_*.do`)                                                       | `data-cleaning.md`                   |
  | Descriptive statistics, estimation, robustness checks, tables, or figures (for example `do_files/03_*` to `do_files/07_*`)                                                           | `analysis.md`                        |
  | Reusable programs in `do_files/functions.do` (including a program moved there from another do-file, such as `07_advanced_programming.do`), or `.config/stata/stata_requirements.txt` | `programs.md`                        |
  | Anything else: bug fixes, refactors, tooling, dependencies, documentation                                                                                                            | default (`pull_request_template.md`) |

If a PR mixes types, use the template for the largest part of the change and describe
the rest under Implementation Notes. If the parts are large, split the PR.

## Who Each Section Is For

  | Section                                                    | Main reader                                           | How to write it                                                                                                                                                                                                                 |
  | :--------------------------------------------------------- | :---------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
  | Summary                                                    | Everyone, including people who did not write the code | Plain language, one to three lines: what changes for someone using the project. Link the issue with `Closes #<number>`.                                                                                                         |
  | Why                                                        | Everyone                                              | The problem, request, or research question behind the change.                                                                                                                                                                   |
  | How to Test                                                | Human reviewers, and AI agents guiding them           | "Author ran" says what the author ran and on which data. Then numbered steps, one action each, each with an "Expected" line saying what the reviewer should see. Mark steps that need project data with "(needs project data)". |
  | Screenshots                                                | Human reviewers                                       | Optional. Before/after images of figures, reports, or anything visual; no images that show data. Delete the section if it does not apply.                                                                                       |
  | Data Safety                                                | Everyone                                              | Tick a box only if it is true for every file in the diff.                                                                                                                                                                       |
  | Data Changes, Outputs, Program Changes, or Behavior Change | Human reviewers                                       | Facts: paths, N before and after, variable names, key takeaways.                                                                                                                                                                |
  | Implementation Notes                                       | AI agents and technical reviewers                     | One line per changed file: what changed and why. Technical terms are fine here.                                                                                                                                                 |
  | Checks                                                     | Everyone                                              | Tick only what was done. For a check that does not apply, leave it unticked and add a short reason.                                                                                                                             |
  | For Reviewers                                              | Reviewers                                             | Leave as written in the template.                                                                                                                                                                                               |
  | Notes                                                      | Everyone                                              | Optional: open questions and follow-up work.                                                                                                                                                                                    |

## Plain-Language Rules

These apply to Summary, Why, and How to Test:

- Write short sentences that someone outside the project can follow.
- Explain a variable or file name the first time it appears (for example, "`hhid`, the
  household ID").
- Spell out acronyms on first use.
- Say what a reviewer should see when the change works, not only what to run.
- Avoid vague phrases such as "fixed some issues" or "various improvements"; name the
  issue or the improvement.

A good How to Test step:

```markdown
1. Run `just stata-script 02_data_preparation`.
   Expected: the log ends with no errors, and the line after the merge reports the same number of households as before (no households lost).
```

## Rules for AI Agents Drafting a PR

1. Build the draft from the diff (`git diff main...HEAD`), the commit messages
   (`git log main..HEAD`), and the template for the PR type. Keep the `pr-type` marker
   on the first line and leave the `<!-- -->` guidance comments in place.
2. Report only commands that were run and whose output was seen. If a step was not run,
   write "not run". Never invent test results, observation counts, outputs, or
   takeaways.
3. Tick a checkbox only when there is evidence for it in this session or from the
   author. Otherwise leave it unticked and add a short reason.
4. Never quote data values, identifiers, or log lines that show observations. Report
   counts, file paths, and error codes instead.
5. Write How to Test so that an agent can later walk a reviewer through it one step at a
   time: one action per step, and an "Expected" line for each.
6. Ask the author for what cannot be derived from the diff, such as the reason for the
   change, the issue number, or a research decision, instead of guessing.
7. Keep each line short. The reviewer reads Summary and How to Test first; put detail in
   Implementation Notes.

## After Review: The Follow-Up Report

After testing a PR, the reviewer posts a follow-up report using
[PR_FOLLOWUP_TEMPLATE.md](PR_FOLLOWUP_TEMPLATE.md). It refers to the numbered steps in
How to Test, so those numbers must not change after review starts; add new steps at the
end instead. [CONTRIBUTING.md](CONTRIBUTING.md) explains how to post it.
