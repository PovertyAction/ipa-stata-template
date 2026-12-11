#!/usr/bin/env python

"""SConstruct file for reproducible Stata analysis.

Based on the statacons tutorial: https://bquistorff.github.io/statacons/.

This file builds the dependency graph for the three-stage pipeline in scripts/.
scons re-runs only the steps whose inputs changed, instead of the whole pipeline.

HOW THE GRAPH IS BUILT
----------------------
Nothing here is hard-coded. The rounds and the topic modules are discovered from
disk, exactly the way Stata discovers them:

  - rounds  : folders scripts/00_cleaning/NN_<name>/   (see scripts/globals.do)
  - modules : files   NN_<topic>.do inside a round     (see round_scan in
                                                        scripts/functions.do)

Adding a round folder, or a module inside one, therefore needs no change to this
file. If the two ever disagree, Stata's own discovery is the authority: fix the
helpers below to match scripts/globals.do.

WHY EVERY NODE RUNS run.do, NOT THE DO-FILE ITSELF
--------------------------------------------------
Every script under scripts/ carries a session guard (`assert "${ipa_init}" != ""`)
and will refuse to run in a bare Stata session. Session setup lives in
scripts/run.do, which takes the file to run as an argument:

    do "scripts/run.do" "00_cleaning/01_baseline/03_income" "baseline"

So each node below calls run.do with `params` and lists the real do-file in
`depends`. Do not change a node to invoke a do-file directly: it will fail the
guard.
"""

import os
import re

from pystatacons import init_env

# Initialize Stata environment.
#
# patch_scons_sig_fns=False is REQUIRED here, and not a preference.
#
# By default pystatacons monkey-patches SCons's file-signature internals so that
# .dta files are compared by Stata datasignature (a timestamp-independent
# checksum of the data) rather than by raw bytes. pystatacons 3.1.0 was written
# against SCons 4.2; this project runs SCons 4.11, whose hashing internals have
# changed. The patch still applies without error, but change detection then
# never fires: scons rebuilds a missing target and nothing else, so editing a
# do-file silently leaves every downstream output stale while reporting
# "up to date". Verified by reducing it to the three-line example from the
# pystatacons tutorial, which shows the same thing.
#
# The cost of turning it off: .dta files are compared byte-for-byte, and Stata
# writes a timestamp into every .dta it saves. So re-running a step always looks
# like a change to the steps below it, and more of the pipeline rebuilds than
# strictly needs to. That is the safe direction to be wrong in -- a build that
# does too much beats one that silently serves stale results.
#
# Re-test this when pystatacons is next upgraded; if it supports the installed
# SCons, drop the argument to get selective .dta rebuilds back.
env = init_env(patch_scons_sig_fns=False)

# =============================================================================
# PATHS
# =============================================================================

PATHS = {
    "data_raw": "data/raw",
    "data_temp": "data/temp",
    "data_clean": "data/clean",
    "data_final": "data/final",
    "scripts": "scripts",
    "cleaning": "scripts/00_cleaning",
    "construct": "scripts/01_construct",
    "analysis": "scripts/02_analysis",
    "logs": "logs",
    "outputs": "outputs",
    "tables": "outputs/tables",
    "figures": "outputs/figures",
    "results": "outputs/results",
    "ado": "ado",
}

# Ensure output directories exist
for path in PATHS.values():
    if not os.path.exists(path):
        os.makedirs(path)

# Set Stata PLUS directory to local ado folder for reproducibility
env.AppendENVPath(name="STATA_PLUS", newpath=os.path.abspath(PATHS["ado"]))

# The runner, the session files and the shared programs. Every node depends on
# these: a change to any of them can change any output.
COMMON_DEPS = [
    "scripts/run.do",
    "scripts/setup.do",
    "scripts/globals.do",
    "scripts/functions.do",
    PATHS["ado"],
]

RUNNER = "scripts/run.do"

# A round folder or module file must be NN_<name>: two digits, an underscore,
# then letters, digits or underscores. Same rule globals.do enforces.
NAME_RE = re.compile(r"^\d\d_[A-Za-z0-9_]+$")


# =============================================================================
# DISCOVERY (mirrors scripts/globals.do and round_scan in scripts/functions.do)
# =============================================================================


def discover_rounds():
    """Return [(folder, round_name)] for every round folder that has raw data.

    A folder whose name starts with '_' is parked and skipped, and a round with
    no raw export yet is skipped, both exactly as globals.do does. Sorted by
    folder name, so the NN_ prefix sets the order.
    """
    cleaning = PATHS["cleaning"]
    if not os.path.isdir(cleaning):
        return []

    rounds = []
    for folder in sorted(os.listdir(cleaning)):
        if folder.startswith("_") or folder.startswith("."):
            continue
        if not os.path.isdir(os.path.join(cleaning, folder)):
            continue
        if not NAME_RE.match(folder):
            continue

        name = folder[3:].lower()

        # Skip rounds with no raw data yet. A hidden file such as .gitkeep does
        # not count as data.
        raw_dir = os.path.join(PATHS["data_raw"], name)
        if not os.path.isdir(raw_dir):
            continue
        if not any(f for f in os.listdir(raw_dir) if not f.startswith(".")):
            continue

        rounds.append((folder, name))

    return rounds


def discover_modules(folder):
    """Return [(stem, topic)] for the topic modules in one round folder.

    01_import_raw.do is the import and 99_merge_modules.do is the merge; both
    are handled separately, so neither is a topic module.
    """
    path = os.path.join(PATHS["cleaning"], folder)
    modules = []
    for fname in sorted(os.listdir(path)):
        if not fname.endswith(".do") or fname.startswith("."):
            continue
        if fname in ("01_import_raw.do", "99_merge_modules.do"):
            continue
        stem = fname[:-3]
        if not NAME_RE.match(stem):
            continue
        modules.append((stem, stem[3:].lower()))
    return modules


def discover_families():
    """Return the outcome families listed in _specs.do, for the table targets.

    This is the one place the graph reads a Stata global from Python. The
    alternative is hard-coding the family names here, which would go stale the
    first time someone edits the pre-analysis plan. If the line cannot be found
    we return [] and simply declare no tab03_* targets: the tables are still
    written, they just do not gate the build.
    """
    specs = os.path.join(PATHS["analysis"], "_specs.do")
    try:
        with open(specs, encoding="utf-8") as fh:
            text = fh.read()
    except OSError:
        return []

    match = re.search(r'^\s*global\s+families\s+"([^"]*)"', text, re.MULTILINE)
    if not match:
        return []
    return match.group(1).split()


ROUNDS = discover_rounds()
FAMILIES = discover_families()

if not ROUNDS:
    print("SConstruct: no round under scripts/00_cleaning/ has raw data yet.")
    print("            Add data/raw/<round>/survey.csv, then re-run scons.")


# =============================================================================
# CLEANING: raw -> temp -> one dataset per module -> one clean file per round
# =============================================================================

round_nodes = {}  # round name -> the clean_<round>.dta node
clean_targets = []

for folder, rnd in ROUNDS:
    # Step 1: import the raw export for this round
    import_do = f"{PATHS['cleaning']}/{folder}/01_import_raw.do"
    import_node = env.StataBuild(
        target=f"{PATHS['data_temp']}/{rnd}/survey.dta",
        do_file=RUNNER,
        params=f'"00_cleaning/{folder}/01_import_raw" "{rnd}"',
        depends=[import_do, f"{PATHS['data_raw']}/{rnd}/survey.csv"] + COMMON_DEPS,
    )

    # Step 2: one node per topic module, each reading the imported survey
    module_targets = []
    for stem, topic in discover_modules(folder):
        module_do = f"{PATHS['cleaning']}/{folder}/{stem}.do"
        module_target = f"{PATHS['data_clean']}/{rnd}/{topic}.dta"
        env.StataBuild(
            target=module_target,
            do_file=RUNNER,
            params=f'"00_cleaning/{folder}/{stem}" "{rnd}"',
            depends=[module_do, f"{PATHS['data_temp']}/{rnd}/survey.dta"] + COMMON_DEPS,
        )
        module_targets.append(module_target)

    # Step 3: merge every module into this round's clean dataset
    merge_do = f"{PATHS['cleaning']}/{folder}/99_merge_modules.do"
    clean_target = f"{PATHS['data_clean']}/{rnd}/clean_{rnd}.dta"
    merge_node = env.StataBuild(
        target=clean_target,
        do_file=RUNNER,
        params=f'"00_cleaning/{folder}/99_merge_modules" "{rnd}"',
        depends=[merge_do] + module_targets + COMMON_DEPS,
    )

    round_nodes[rnd] = merge_node
    clean_targets.append(clean_target)

    # Per-round alias, e.g. `scons clean-baseline`
    Alias(f"clean-{rnd}", merge_node)

Alias("cleaning", list(round_nodes.values()))


# =============================================================================
# CONSTRUCT: every clean round -> one analysis dataset
# =============================================================================

# The construct stage has a single output. The rounds are stacked and the
# analysis variables built in one file, so there is no intermediate panel
# dataset to declare here.
construct = env.StataBuild(
    target=f"{PATHS['data_final']}/analysis_data.dta",
    do_file=RUNNER,
    params='"01_construct/00_master_construct"',
    depends=[
        f"{PATHS['construct']}/00_master_construct.do",
        f"{PATHS['construct']}/01_construct_panel.do",
    ]
    + clean_targets
    + COMMON_DEPS,
)

Alias("construct", construct)
Alias("data", list(round_nodes.values()) + [construct])


# =============================================================================
# ANALYSIS: analysis data -> results warehouse -> tables and figures
# =============================================================================

ANALYSIS_DATA = f"{PATHS['data_final']}/analysis_data.dta"
SPECS = f"{PATHS['analysis']}/_specs.do"
WAREHOUSE = f"{PATHS['results']}/results_warehouse.dta"

# Shared by every analysis node
analysis_deps = [ANALYSIS_DATA, SPECS] + COMMON_DEPS

balance = env.StataBuild(
    target=f"{PATHS['tables']}/tab01_balance.tex",
    do_file=RUNNER,
    params='"02_analysis/01_balance"',
    depends=[f"{PATHS['analysis']}/01_balance.do"] + analysis_deps,
)

# NOTE: 02_descriptives.do also writes tab02_descriptives_by_round.tex, but only
# when more than one round is active. scons errors on a declared target that was
# not produced, so that file is left undeclared. It is still rewritten whenever
# this node runs.
descriptives = env.StataBuild(
    target=f"{PATHS['tables']}/tab02_descriptives.tex",
    do_file=RUNNER,
    params='"02_analysis/02_descriptives"',
    depends=[f"{PATHS['analysis']}/02_descriptives.do"] + analysis_deps,
)

warehouse = env.StataBuild(
    target=WAREHOUSE,
    do_file=RUNNER,
    params='"02_analysis/03_results_warehouse"',
    depends=[f"{PATHS['analysis']}/03_results_warehouse.do"] + analysis_deps,
)

# One table per outcome family, read from the warehouse rather than re-estimated
tables_main = env.StataBuild(
    target=[f"{PATHS['tables']}/tab03_main_{fam}.tex" for fam in FAMILIES],
    do_file=RUNNER,
    params='"02_analysis/04_tables_main"',
    depends=[f"{PATHS['analysis']}/04_tables_main.do", WAREHOUSE] + analysis_deps,
)

# NOTE: fig02_treatment_effects.pdf is written only when the warehouse exists and
# holds rows, so it is left undeclared for the same reason as the by-round table.
figures = env.StataBuild(
    target=f"{PATHS['figures']}/fig01_outcome_distribution.pdf",
    do_file=RUNNER,
    params='"02_analysis/05_figures"',
    depends=[f"{PATHS['analysis']}/05_figures.do", WAREHOUSE] + analysis_deps,
)

robustness = env.StataBuild(
    target=[
        f"{PATHS['tables']}/tab04_robustness_specification.tex",
        f"{PATHS['tables']}/tab04_robustness_sample.tex",
    ],
    do_file=RUNNER,
    params='"02_analysis/06_robustness"',
    depends=[f"{PATHS['analysis']}/06_robustness.do"] + analysis_deps,
)

Alias("warehouse", warehouse)
Alias("tables", [balance, descriptives, tables_main, robustness])
Alias("figures", figures)
Alias("analysis", [balance, descriptives, warehouse, tables_main, figures, robustness])


# =============================================================================
# DEFAULT TARGET
# =============================================================================

Alias(
    "all",
    list(round_nodes.values())
    + [construct, balance, descriptives, warehouse, tables_main, figures, robustness],
)

Default("all")


# =============================================================================
# CLEAN
# =============================================================================

# Remove generated files while preserving .gitkeep, so the folder structure that
# the template ships with survives a clean.
if GetOption("clean"):
    import glob

    dirs_to_clean = [
        PATHS["data_temp"],
        PATHS["data_clean"],
        PATHS["data_final"],
        PATHS["tables"],
        PATHS["figures"],
        PATHS["results"],
        PATHS["logs"],
    ]
    for d in dirs_to_clean:
        if os.path.exists(d):
            for item in glob.glob(os.path.join(d, "**", "*"), recursive=True):
                if os.path.isfile(item) and not item.endswith(".gitkeep"):
                    os.remove(item)
