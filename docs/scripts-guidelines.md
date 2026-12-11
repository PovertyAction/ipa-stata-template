# How the `scripts/` folder is organized

## The three stages

```text
data/raw/<round>/survey.csv
  -> 00_cleaning   -> data/clean/<round>/clean_<round>.dta   (one file per round)
  -> 01_construct  -> data/final/analysis_data.dta            (one analysis dataset)
  -> 02_analysis   -> outputs/tables/, outputs/figures/
```

  | Stage           | What it owns                                               | What it hands on         |
  | ---             | ---                                                        | ---                      |
  | `00_cleaning/`  | Making each round's raw export usable on its own terms     | One clean file per round |
  | `01_construct/` | Stacking the rounds, then building analysis variables once | One analysis dataset     |
  | `02_analysis/`  | Estimating and exporting tables and figures                | Analysis outputs         |

Each stage reads and writes files on disk, so each runs on its own in a fresh Stata
session. You do not have to re-clean in order to re-run a regression.

## The rule

**Round-specific work ends when cleaning ends.** Everything downstream is
round-agnostic: it treats the round as a variable in the data (`round` and `round_num`),
not as a folder on disk. Every other section here is why.

## Why cleaning is split by round

**Instruments drift.** Between baseline and endline a variable gets renamed, a module is
added, an answer code changes. That is genuinely different code, so it gets genuinely
different files. Each round folder is self-contained — to add a round you copy an
existing folder and edit the copy.

What each round folder must hand downstream:

- `01_import_raw.do` first (the number reserves it), `99_merge_modules.do` last.
- Topic modules numbered 02–98, one per section of the questionnaire (e.g. Education,
  Health, Income, Demographics, etc).
- A module's filename is the dataset it saves: `03_income.do` saves `income.dta`. The
  merge step checks this, so the two cannot drift apart.
- The same ID variable in every module, and **never drop observations** — flag them
  instead. The merge requires every module to carry exactly the same set of IDs.

## Why there is only one analysis folder

The intuitive layout is a cleaning *and* an analysis folder per round (as issue #30
originally discussed): `script/cleaning/baseline` + `scripts/analysis/baseline`, then
`scripts/cleaning/endline` + `scripts/analysis/endline`. Don't. Here is what goes wrong.

You end up with N copies of the same specification. The controls, the sample
restriction, the clustering and the outcome list now live in two places, and nothing
keeps them equal (or at least is harder to maintain). Six months in, the baseline folder
excludes implausible ages and the endline folder does not (for example), and every
comparison between the rounds is partly measuring that difference instead of a real one.
Nobody decided this; it accumulated.

There is also nowhere to put the estimate you actually want. A pooled regression, a
difference-in-differences, anything that spans rounds belongs to no single round's
folder, so it gets written twice or dumped in whichever folder was open at the time. And
when a referee asks you to add one control, that is one edit per round folder, and you
will miss one.

The proposed structure here removes the possibility rather than warning against it. One
specification lives in `02_analysis/_specs.do` — the treatment variable, the controls,
the clustering, the sample restriction, the outcome families. The round enters the
regression as a variable, not a folder:

```stata
global fe "i.round_num"    // round fixed effects, the default spec
```

So a change to the specification is one edit, applied to every round by construction.

## Where the rounds get joined

In `01_construct/01_construct_panel.do`, which **appends** the rounds — stacks their
rows — rather than merging them side by side. It adds two variables: `round`, a string
holding the round name taken from the folder, and `round_num`, its numeric twin via
`encode`, because fixed effects and `xt-` commands need a number.

The panel's defining property is then asserted — `isid ${id} round_num`, one observation
per unit per round — which also catches an ID accidentally reused across rounds.
Appending is deliberately where cross-round inconsistencies surface: a variable stored
as a string in one round and numeric in another stops the pipeline here, the right place
to find out.

The same file then builds the analysis variables, over the stacked panel. This is done
here instead of the per round cleaning stages, and in the same file as the append so
that no one can run one without the other. Building an index separately per round would
risk the rounds ending up with different definitions, so a difference between them could
be the measure drifting rather than a real change.

## Rounds are discovered, not declared

Nothing lists the rounds. `globals.do` reads the folders under `scripts/00_cleaning/`,
which must be named `NN_<roundname>`: the two-digit prefix sets the survey order and is
then stripped, so `01_baseline/` becomes round `baseline` and writes to
`data/clean/baseline/`. There is no list that can fall out of step with the files on
disk. A round is only *active* if `data/raw/<round>/` actually contains data, which is
why the empty `02_midline/` and `03_endline/` folders are harmless: they reserve the
survey order without activating anything, and are reported as skipped.

**The one thing to watch:** because rounds are discovered from what is on disk, a
missing raw export silently changes the run. That round drops out of the analysis
dataset, and since balance is tested on the first *active* round, it can change which
round that is. If a round seems to have vanished, check `data/raw/<round>/` before
anything else.

Two places in analysis are round-aware on purpose, so don't "fix" them: `01_balance.do`
keeps only the first round, because balance is a baseline property and testing it on
pooled data would mix in post-treatment differences; `02_descriptives.do` adds a
by-round table only when more than one round exists.

## When to deviate

Rarely. A genuinely separate study population, or a round published on its own with no
pooled estimate ever intended, can justify its own analysis folder. Wanting a
round-specific table does not — write it in the shared folder with a round filter. If
you do deviate, write down why in the folder, because the next RA will assume it was an
accident.

Further detail lives in the header comment of each do-file; the masters
(`00_master_*.do`) explain how their stage decides what to run.
