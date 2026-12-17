<!--
PR FOLLOW-UP REPORT. Use after testing a PR, to confirm what worked or report issues before merging.
Post it as the body of your GitHub review: Approve if everything worked, Request changes otherwise.
With the GitHub CLI, if every step worked: gh pr review <number> --approve --body-file <filled-report>.md
If something failed: gh pr review <number> --request-changes --body-file <filled-report>.md
AI agents can fill this from the reviewer's test run; see .github/PR_GUIDELINES.md and .github/CONTRIBUTING.md.
Never paste survey data, respondent names, IDs, phone numbers, or GPS coordinates here.
-->

## PR Follow-up

- Tested commit: <!-- short SHA from the PR's Commits tab -->
- Environment:
  <!-- Stata version and edition, operating system, data used (sample | synthetic | project) -->
  <!-- lang: stata -->

### Changes Reviewed

<!-- For: reviewers. One row per step in the PR's "How to Test" section. Result: ✅ worked | ❌ failed | ⏭ not run. -->

  | Step | Result | Notes |
  | :--- | :----- | :---- |
  | 1    |        |       |
  | 2    |        |       |

### Failures

<!--
For: the PR author and AI agents. One item per failed step: where it stopped and the error.
Give the error code and file:line only; never paste log lines that show data values.
Example: Step 2: do_files/02_data_preparation.do:45, r(111) "variable hhid not found"
-->

- Step :

### Actions Taken

<!-- For: AI agents and the PR author. What the reviewer changed to get past a failure, and how it changes the PR. Include commit SHAs if pushed. Write "none" if nothing. -->

### Additional Comments

<!-- For: the PR author and AI agents. Other issues found while testing, reproducing, or setting up. Tag each item [this PR] or [follow-up]. -->

**Verdict:** <!-- ready to merge | changes needed -->
