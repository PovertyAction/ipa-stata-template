# Contributing and Reviewing Pull Requests

This guide covers how to open a pull request (PR) in this repository, which PR template
to use, what human and AI reviewers check, and how reviewers report test results. It
applies to the template repository and to every project created from it.

Two companion files, written for both people and AI agents:

- [PR_GUIDELINES.md](PR_GUIDELINES.md): how to write the PR description, section by
  section.
- [PR_FOLLOWUP_TEMPLATE.md](PR_FOLLOWUP_TEMPLATE.md): the report a reviewer posts after
  testing a PR.

## Branches

Follow the branch naming scheme the repository already uses (check with
`git branch -r`). If it has none, use the prefixes on the IPA Knowledge Hub
[Contributing page](https://data.poverty-action.org/CONTRIBUTING.html). Do not push
directly to `main`; open a PR.

## Choose a PR Template

Each template shares the same core sections (Summary, Why, How to Test, Data Safety,
Implementation Notes, Checks, For Reviewers, Notes) and adds one block for its type of
work.

  | Template                         | Use for                                                                                     | How to load it                                                                                |
  | :------------------------------- | :------------------------------------------------------------------------------------------ | :-------------------------------------------------------------------------------------------- |
  | Code fix / maintenance (default) | Bug fixes, refactors, tooling, dependencies, documentation                                  | Loads automatically on every new PR                                                           |
  | Data cleaning                    | Import, cleaning, recoding, merges, appends, reshapes, variable construction                | Add `?template=data-cleaning.md` to the PR URL, or `gh pr create --template data-cleaning.md` |
  | Analysis                         | Descriptive statistics, estimation, robustness checks, tables, figures                      | Add `?template=analysis.md` to the PR URL, or `gh pr create --template analysis.md`           |
  | Programs                         | New or changed reusable programs in `do_files/functions.do`, new third-party Stata packages | Add `?template=programs.md` to the PR URL, or `gh pr create --template programs.md`           |

The full URL form is:

```text
https://github.com/<owner>/<repo>/compare/main...<branch>?expand=1&template=analysis.md
```

The template files live in `.github/pull_request_template.md` (default) and
`.github/PULL_REQUEST_TEMPLATE/`.

## Fill In the Template

[PR_GUIDELINES.md](PR_GUIDELINES.md) explains who each section is for and how to write
it, including rules for AI agents that draft PRs. In short: write Summary, Why, and How
to Test in plain language; give numbered test steps, each with what the reviewer should
see; put technical detail in Implementation Notes; and tick only the checks that were
actually done. Text inside `<!-- -->` markers is guidance; it stays hidden in the posted
PR, so there is no need to delete it.

Never paste survey data, respondent names, IDs, phone numbers, GPS coordinates, or other
personal information into a PR, its comments, or screenshots. Describe the data instead
(for example, "baseline survey, 1,204 households").

Datasets, logs, and outputs are gitignored, so reviewers cannot see them in the diff.
The Data Changes block (cleaning) and the Outputs table (analysis) exist to describe
them: which file, which script produced it, what changed, and the key takeaway.

## Before Requesting Review

Run these from the project root and report them in the "Author ran" line of "How to
Test":

```bash
just stata-run                          # Full pipeline from do_files/00_run.do
grep -nE '^r\([0-9]+\);' logs/*.log     # Stata error codes in the logs
just lint-stata-file do_files/<file>.do # Stata linter (not run in CI)
just check                              # Git hooks: markdown, spelling, YAML, Python (also run in CI)
```

## Review a PR

Reviews have two parts. They check different things, and neither replaces the other.

  | Reviewer                                                              | Focus                                                                                                                                                                                                     |
  | :-------------------------------------------------------------------- | :-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
  | Human (a team member or a GRDS member listed in `.github/CODEOWNERS`) | Research logic, data decisions, and outputs: are the cleaning decisions and specifications right for the research question, are changes in N explained, and do the key takeaways follow from the numbers? |
  | AI (Claude Code, GitHub Copilot, or another AI reviewer)              | Consistency, style, and mechanical errors across the diff, using the lanes below.                                                                                                                         |

The lanes below apply to any AI reviewer:

- **Claude Code:** no review runs automatically. To ask for a review that follows the
  lanes, comment on the PR:
  `@claude review this PR using the AI review lanes in .github/CONTRIBUTING.md`.
- **GitHub Copilot:** add Copilot as a reviewer from the PR's Reviewers menu. Copilot
  code review reads repository instructions from `.github/copilot-instructions.md`, not
  from this file, so this repository does not yet point Copilot to the lanes.

## AI Review Lanes

Instructions for AI reviewers:

1. Read the PR description, the diff, and this file. The `pr-type` marker on the first
   line of the PR description gives the type of work, and the "For Reviewers" section
   lists the lanes to run.
2. If the tool supports subagents, run one subagent per lane, in parallel, each
   reviewing only its lane. Otherwise, review the lanes one at a time.
3. Before reporting a finding, confirm it against the code: it must point to a specific
   `path:line`. Drop findings that cannot.
4. Report each finding as `path:line`, a one-sentence description, and a severity tag
   from the legend below, following the severity rules after the lane table. Report "no
   findings" for a lane that found nothing.
5. Do not open data files, and never quote data values from logs or outputs. Do not run
   code that needs project data.
6. End with a short combined summary: blocking findings first, then the rest.

  | Lane                                                      | What to check                                                                                                                                                                                                                                                                                              |
  | :-------------------------------------------------------- | :--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
  | 1. Reproducibility                                        | Code runs from the master do-file (`do_files/00_run.do`) without manual steps; paths use globals, with no `cd` or absolute paths; every random step has a `set seed` before it, and sorts with ties use a unique key or `sort, stable`; new packages are listed in `.config/stata/stata_requirements.txt`. |
  | 2. Code consistency and style                             | Follows the Hub's [Coding in Stata](https://data.poverty-action.org/software/stata/coding-stata.html) guidance and the existing code: naming, comments, indentation, reuse of programs in `do_files/functions.do` instead of duplicated code.                                                              |
  | 3. Data integrity                                         | Keys are checked (`isid`, `verify_keys`); merges and reshapes are followed by `assert` checks; changes in N are explained in the PR; extended missing values (`.d .r .n .o .s`) are used consistently; `datasignature` calls match the datasets they protect.                                              |
  | 4. Outputs                                                | Every output in the PR's Outputs table is written by code in the repository, under `outputs/`; table and figure titles, labels, and notes are present; the stated sample and specification match the code.                                                                                                 |
  | 5. Data safety                                            | No data files in the diff (synthetic `data/raw/sample_*` files excepted); no personal identifiers in code, comments, or the description; raw data is read, never overwritten.                                                                                                                              |
  | 6. Description vs diff                                    | Every claim in the PR description matches the diff; Implementation Notes cover every changed file; the How to Test steps match the change and can be run as written; flag changes the description does not mention, and ticked checks that the diff contradicts.                                           |
  | 7. Downstream impact (fix / maintenance and programs PRs) | Other scripts that read the changed variables, datasets, programs, or paths; whether a rename, a new program syntax, or a behavior change breaks them silently.                                                                                                                                            |

Severity rules for AI reviewers:

- ⭐⭐⭐ (blocks approval): changes results or the estimation sample, loses or
  duplicates observations, breaks the pipeline, modifies raw data, or exposes personal
  identifiers.
- ⭐⭐ (fix now or later): weakens reproducibility or maintainability without changing
  current results, such as a hard-coded path, a missing seed, or an undocumented
  program.
- ⭐ (suggestion): style, naming, or readability.
- ❓ (question): the diff alone does not show whether something is a problem.
- Skip ⛏ nitpicks that a linter would catch.

## Review Comment Legend

Human and AI reviewers tag comments with these markers so authors can tell blocking
issues from suggestions.

  |        | `:code:`                  | Meaning                                                                                                 |
  | :----: | :-----------------------: | :------------------------------------------------------------------------------------------------------ |
  | 😃👍💯 | `:smiley:` `:+1:` `:100:` | I like this, and I want the author to know it. Highlights the positive parts of a review.               |
  | ⭐⭐⭐ |  `:star: :star: :star:`   | Important to fix before the PR can be approved. Includes the reason and a suggested improvement.        |
  |  ⭐⭐  |      `:star: :star:`      | Important to fix, but does not block approval. Can be fixed in this PR or later.                        |
  |   ⭐   |         `:star:`          | Worth considering; a suggestion, not a requirement.                                                     |
  |   ❓   |       `:question:`        | A question that needs a response, with enough context to answer it.                                     |
  |   📝   |         `:memo:`          | An explanatory note or comment that requires no action.                                                 |
  |   ⛏    |         `:pick:`          | A nitpick that requires no change, often a style or formatting preference that a linter should enforce. |
  |   ♻️   |        `:recycle:`        | A refactoring suggestion, with enough context to act on.                                                |

## Report Test Results

After testing a PR, post a follow-up report so the author knows what worked and what did
not. Copy [PR_FOLLOWUP_TEMPLATE.md](PR_FOLLOWUP_TEMPLATE.md), fill it in, and post it as
the body of your GitHub review: Approve if everything worked, Request changes otherwise.
With the GitHub CLI:

```bash
gh pr review <number> --approve --body-file <filled-report>.md          # every step worked
gh pr review <number> --request-changes --body-file <filled-report>.md  # something failed
```

The report has one row per numbered step in the PR's How to Test section, marked worked,
failed, or not run. For failures, give the error code and `file:line`, never log lines
that show data values. AI agents can fill the report from the reviewer's test run, and
can read a posted report to guide the author through the fixes.

## For Template Maintainers: Porting to R and Python

The four PR templates and the follow-up template are designed to be copied to
`ipa-R-template` and `ipa-python-template`. The default template
(`pull_request_template.md`) has no language-specific lines and is copied unchanged. In
the other templates, each Stata-specific item ends with `<!-- lang: stata -->`. An item
is a list item, or a field such as "Author ran:" with its guidance comment. Long items
wrap over several lines, so the marker can sit on a line of its own. Replace each marked
item whole, the Stata entries in the lane table above, and the Stata paths in
[PR_GUIDELINES.md](PR_GUIDELINES.md).

  | Item            | Stata (this repository)                    | R (`ipa-R-template`)                                        | Python (`ipa-python-template`)                          |
  | :-------------- | :----------------------------------------- | :---------------------------------------------------------- | :------------------------------------------------------ |
  | Run pipeline    | `just stata-run`                           | `just r-run`; one script: `just r-script <name>`            | no pipeline: run the changed script, notebook, or tests |
  | Run all checks  | `just check` (prek)                        | `just check-all` (hooks and `rv sync --locked`)             | `uv run pre-commit run --all-files`                     |
  | Linter          | `just lint-stata-file <file>` (local only) | `just lint-r` (jarl), `just fmt-r` (air)                    | `just lint-py` (ruff)                                   |
  | Key checks      | `isid`, `verify_keys`, `datasignature`     | `verify_keys()` in `R_scripts/functions.R`                  | `DataFrame.duplicated()`, `pandera`, `assert`           |
  | Package list    | `.config/stata/stata_requirements.txt`     | `rproject.toml`, `rv.lock`                                  | `pyproject.toml`, `uv.lock`                             |
  | Log error check | `grep -nE '^r\([0-9]+\);' logs/*.log`      | `grep -n "Pipeline completed successfully" logs/00_run.log` | tracebacks in the console or logging output             |
  | Missing values  | extended missing values `.d .r .n .o .s`   | `NA`, `haven::tagged_na()`                                  | `pd.NA` with documented codes                           |
  | Seed            | `set seed`                                 | `set.seed()`                                                | `numpy.random.default_rng(seed)`                        |

The R and Python commands were checked against each repository's `Justfile` in December
2026. Confirm them again when porting.

### Keep the Three Templates in Sync

Each template keeps its own copy of these files, adapted to its language. When a PR
changes the default template, [PR_GUIDELINES.md](PR_GUIDELINES.md),
[PR_FOLLOWUP_TEMPLATE.md](PR_FOLLOWUP_TEMPLATE.md), or the review lanes in this file:

1. Open the matching PR in `ipa-R-template` and `ipa-python-template`, or an issue there
   that links to this PR.
2. Copy the default template (`pull_request_template.md`) unchanged; it must stay
   identical in all three repositories.
3. Link the R and Python PRs or issues in this PR's Notes section.
