# Stata Project Template for Reproducible Research

A template repository for reproducible Stata analysis projects using modern workflow
tools and best practices. This template integrates **IPA's Data Cleaning Guide** and
Stata coding standards with established practices from leading development economics
research groups.

> [!WARNING]
> NEVER COMMIT DATA FILES TO GITHUB.
>
> NEVER USE AI ASSISTANTS WITH PERSONALLY IDENTIFIABLE DATA.
>
> YOU ARE REQUIRED TO REMOVE IDENTIFYING INFORMATION **BEFORE** CONNECTING AI
>
> ASSISTANTS OR STORING IN ANY UNENCRYPTED LOCATION.

## Use This Template

If you want to use this template for your own project:

1. Click the green **Use this template** button at the top of this page
2. Select **Create a new repository**
3. On the "Create a new repository" page:
   1. Start with a template: `PovertyAction/ipa-stata-template`
   2. Include all branches: Off
   3. Select Owner, Repository name, Description, and Configuration as desired.
4. Click the green **Create repository** button.

## Quick Start (Minimal Setup)

> [!TIP]
> If you are new to this repository, start here but be sure to read the full README as
> well as the [Getting Started Guide](./docs/getting-started.md).

Get started with just **Git** and **Stata** - no additional tools required.

### Prerequisites

- Git installed ([download](https://git-scm.com/))
  - Windows: `winget install --id Git.Git -e`
  - macOS: `brew install git`
  - Linux: Use your package manager, e.g., `sudo apt install git`, `brew install git`
- Stata 17+ installed and licensed

### Steps

1. **Clone the repository**

   ```bash
   git clone https://github.com/PovertyAction/ipa-stata-template.git
   cd ipa-stata-template
   ```

2. **Configure your Stata path**

   Copy `.env.example` to `.env` and set your Stata executable path:

   ```bash
   # Windows example
   STATA_CMD='C:\Program Files\Stata18\StataSE-64.exe'
   STATA_EDITION='se'

   # macOS example
   # STATA_CMD='/Applications/Stata/StataSE.app/Contents/MacOS/StataSE'

   # Linux example
   # STATA_CMD='/usr/local/stata18/stata-se'
   ```

3. **One-time setup** (install `setroot` package)

   ```bash
   # From command line - run once to install dependencies
   just stata-setup

   # Or from Stata directly:
   do setup.do
   ```

4. **Run the analysis pipeline**

   Open Stata and run `scripts/run.do`. It is the entry point for everything: it finds
   the project root, sets up the session, and then runs the pipelines.

   ```stata
   // Full pipeline: cleaning, then construct, then analysis
   do "scripts/run.do"

   // Or set up the session only, then pick what to run
   do "scripts/run.do" setup
   do "scripts/00_cleaning/00_master_cleaning.do"     // cleaning only
   do "scripts/01_construct/00_master_construct.do"   // construct only
   do "scripts/02_analysis/00_master_analysis.do"     // analysis only

   // Or run a single do-file (path relative to scripts/, without .do)
   do "scripts/run.do" "00_cleaning/01_baseline/03_income"
   ```

   > [!TIP]
   > You do not need to `cd` first. `run.do` uses `setroot` to walk up from wherever
   > Stata is running until it finds the `.here` marker, then moves there. Starting
   > Stata anywhere inside the project folder is enough.
   >
   > Run `do "scripts/run.do" setup` once per Stata session before calling a pipeline
   > master on its own. The masters stop with a message if you forget.

5. **Check outputs**

   - Results warehouse: `outputs/results/results_warehouse.dta`
   - Tables: `outputs/tables/`
   - Figures: `outputs/figures/`
   - Logs: `logs/`

That's it! You now have a reproducible Stata workflow.

### How Path Resolution Works

The template uses `setroot` to automatically find the project root by looking for a
`.here` marker file. This means:

- **No `c(pwd)` dependency** - scripts work regardless of where Stata is launched
- **No user-specific `if c(user)` blocks** - paths resolve automatically
- **Full adopath isolation** - only BASE + local `ado/` for reproducibility
- **Runner pattern** - run individual scripts with proper environment setup

### Separating Code and Data Paths

The template supports storing code and data in **separate locations**. This is useful
when:

- Data is stored in a Cryptomator vault
- Data is synced via Box/Dropbox/OneDrive to different locations on each machine
- Multiple team members work from different directory structures
- You want to keep large data files outside your git repository

#### Setup for Separate Data Storage

1. **Copy the template file**:

   ```bash
   # Windows Command Prompt or bash
   cp config.do.template config.do

   # Windows PowerShell

   Copy-Item config.do.template config.do
   ```

   > [!IMPORTANT]
   > **Never commit `config.do`** - it's gitignored for a reason (contains user-specific
   > paths). Always commit `config.do.template` so others know how to configure theirs.

2. **Edit `config.do`** to set your data path:

   ```stata
   // Example: Dropbox
   global data_root "C:/Users/YourName/Dropbox/Research/ProjectName/data"

   // Example: External drive (macOS)
   global data_root "/Volumes/ExternalDrive/research-data/ProjectName"
   ```

3. **Run your analysis** as usual - paths are resolved automatically:

   ```bash
   just stata-run
   ```

#### Default Behavior (Everything Together)

If you don't create a `config.do` file, the template uses default paths:

```stata
data/raw/     -> [project_root]/data/raw/
data/clean/   -> [project_root]/data/clean/
data/final/   -> [project_root]/data/final/
```

#### Path Variables Reference

After setup, these globals are available in all scripts:

**Data paths** (customizable via `config.do`):

- `${data_root}` - Root of all data folders
- `${data_raw}` - Raw/original data
- `${data_clean}` - Cleaned data
- `${data_final}` - Final analysis datasets

**Code/output paths** (always in project root):

- `${project_path}` - Project root (from setroot)
- `${scripts}` - Do-files directory
- `${outputs}` - All outputs
- `${tables}` - Regression tables
- `${figures}` - Figures and graphs
- `${logs}` - Log files

> [!TIP]
> **Want more automation?** See [Advanced Setup](#advanced-setup) below for:
>
> - `just` task runner for common commands
> - `scons` for dependency tracking (rebuild only what changed)
> - `nbstata` for running Stata interactively in VS Code
> - Git hooks (prek) for automatic code quality checks

----------------------------------------------------------------------------------------

## Project Structure

```text
├── README.md                           # Important information about the project. Keep this updated, provide additional documentation as needed in `/docs`.
├── .here                               # Project root marker (for setroot)
├── .env                                # Stata configuration (gitignored) (copy from .env.example)
├── config.do.template                  # Template for user-specific data paths
├── config.do                           # User-specific data paths (gitignored) (copy from config.do.template)
├── .config/                            # Configuration files for packages and tools
│   ├── quarto/                         # Config for Quarto formatting Quarto Markdown documents
│   └── stata/                          # Stata package requirements
│       ├── install_packages.do         # Script to install required Stata packages
│       ├── stata_requirements.txt      # List of required Stata packages
│       ├── lint_project.do             # Runs the style linter over every do-file folder
│       └── check_linter.do             # Checks the linter is ready to run
├── setup.do                            # One-time setup script
├── data/                               # Data files (DO NOT COMMIT SENSITIVE DATA OR LARGE FILES TO GIT/GITHUB)
│   ├── raw/<round>/                    # Original, immutable data files, one folder per survey round
│   ├── temp/<round>/                   # Raw data converted to .dta, so modules can pull single columns
│   ├── clean/<round>/                  # One file per cleaning module, plus the merged clean_<round>.dta
│   └── final/                          # panel.dta (rounds stacked) and analysis_data.dta
├── scripts/                            # Stata do-files: three standalone pipelines
│   ├── run.do                          # ENTRY POINT: chains the pipelines; also the single-file runner
│   ├── setup.do                        # Session setup: finds the root, isolates the ado path
│   ├── globals.do                      # Paths, ID, seed; reads which rounds exist  <- EDIT THIS
│   ├── functions.do                    # Reusable helper programs
│   ├── 00_cleaning/                    # PIPELINE 1: raw data -> clean_<round>.dta
│   │   ├── 00_master_cleaning.do       # Runs the cleaning pipeline, round by round
│   │   └── 01_baseline/                # One folder per survey round, named NN_<round>
│   │       ├── 01_import_raw.do        # CSV -> .dta, once per round
│   │       ├── 02_demographics.do      # One do-file per survey topic
│   │       ├── 03_income.do
│   │       ├── 04_education.do
│   │       ├── 05_treatment.do         # Treatment assignment
│   │       └── 99_merge_modules.do     # Merges the modules 1:1 into clean_<round>.dta
│   ├── 01_construct/                   # PIPELINE 2: clean data -> analysis_data.dta
│   │   ├── 00_master_construct.do      # Runs the construct pipeline
│   │   └── 01_construct_panel.do       # Stacks the rounds, then builds analysis variables
│   ├── 02_analysis/                    # PIPELINE 3: analysis_data.dta -> warehouse -> tables, figures
│   │   ├── 00_master_analysis.do       # Runs the analysis pipeline
│   │   ├── _specs.do                   # The specification: controls, FE, clustering, outcome families
│   │   ├── 01_balance.do               # Balance table
│   │   ├── 02_descriptives.do          # Summary statistics
│   │   ├── 03_results_warehouse.do     # Estimates every pre-specified regression into one dataset
│   │   ├── 04_tables_main.do           # Main tables, built from the warehouse
│   │   ├── 05_figures.do               # Figures
│   │   └── 06_robustness.do            # Robustness checks
│   └── demo/                           # nbstata demo files, not part of the pipeline
├── examples/                           # Teaching examples, not part of the pipeline
├── ado/                                # Local Stata packages (for reproducibility)
├── outputs/
│   ├── results/                        # results_warehouse.dta: every estimate, one row each
│   ├── figures/                        # Figures (.pdf, .png files)
│   └── tables/                         # Regression tables (.tex, .md files)
├── logs/                               # Log files from Stata runs (should be gitignored)
├── reports/                            # Generate reports (e.g., Quarto, LaTeX)
└── docs/                               # Project documentation
```

### Understanding `run.do`

`run.do` chains the three pipelines. Each has a switch, so you can skip the stages you
are not working on:

```stata
// Change to 0 to skip during development
local run_cleaning  = 1
local run_construct = 1
local run_analysis  = 1
```

Each pipeline's own master has finer switches. For example
`scripts/02_analysis/00_master_analysis.do`:

```stata
local do_balance      = 1
local do_descriptives = 1
local do_warehouse    = 1   // estimate everything into the results warehouse
local do_tables       = 1   // tables, read from the warehouse
local do_figures      = 1
local do_robustness   = 1
```

This allows you to quickly iterate on specific parts without re-running everything.

### The three pipelines

Each pipeline reads files from disk and writes files to disk, so each one runs on its
own in a fresh Stata session. You do not have to re-clean in order to re-run a
regression.

```text
data/raw/<round>/survey.csv
  -> 00_cleaning   -> data/clean/<round>/clean_<round>.dta
  -> 01_construct  -> data/final/analysis_data.dta
  -> 02_analysis   -> outputs/results/results_warehouse.dta
                      -> outputs/tables/*.tex, outputs/figures/*.pdf
```

**Cleaning** is organised by survey topic, inside one folder per round. Each file in
`00_cleaning/01_baseline/` pulls only its own columns out of the round's data
(`use id income* using ...`), cleans them, and saves its own file; `99_merge_modules.do`
joins them back together on the ID. That is what makes a long cleaning stage manageable:
a change to the livestock module cannot disturb the savings module, and two people can
clean two topics at once without a merge conflict.

**Construct** runs once over all rounds stacked together, not once per round. If an
asset index were built separately at baseline and at endline, a difference between the
rounds could be the measure drifting rather than a real change. Building it once makes
that impossible.

**Analysis** takes its specification from `02_analysis/_specs.do`: controls, fixed
effects, clustering, and one macro per outcome family from the pre-analysis plan. Table
file names map to PAP table numbers, so a revision to the PAP is a one-file edit.

Estimation and presentation are kept apart. `03_results_warehouse.do` runs every
pre-specified regression once and stores the numbers in a single tidy dataset,
`outputs/results/results_warehouse.dta`: one row per outcome per specification, with the
coefficient, standard error, p-value, confidence interval, N and control mean. The
tables and the coefficient plot read that dataset instead of re-estimating, so the same
number appears in a table, a figure and a report without any regression being run twice.

### Adding a survey round or a cleaning module

Nothing lists the rounds or the modules: the folders do.

**A new cleaning module**: add a do-file to the round's folder, numbered between 02 and
98, e.g. `scripts/00_cleaning/01_baseline/06_livestock.do`. It must save `livestock.dta`
(the file name and the dataset name have to match). The next run picks it up and merges
it.

**A new round**: copy an existing round folder to the next number, e.g.
`scripts/00_cleaning/02_midline/`, put that round's export at
`data/raw/midline/survey.csv`, and edit the copied files for whatever changed in the
instrument. A round with no raw data yet is skipped automatically and listed in the log.

----------------------------------------------------------------------------------------

## Advanced Setup

For teams wanting additional automation, code quality tools, and VS Code integration.

### Prerequisites for Advanced Features

- Everything from Quick Start, plus:
- `just` command runner ([install](https://github.com/casey/just#installation))
- For full setup: `uv` Python manager

### Option A: Task Runner Only (+just)

Install `just` and use simple commands instead of typing full Stata paths:

```bash
# Windows
winget install --id Casey.Just -e

# macOS/Linux
brew install just
```

Now you can run:

```bash
just stata-setup                    # One-time setup (install setroot + packages)
just stata-run                      # Run the full pipeline
just stata-script 00_cleaning/01_baseline/03_income  # Run a single do-file
just stata-config                   # Show your Stata configuration
just help                           # See available commands
```

### Option B: Full Development Environment

For the complete setup including Python tools, nbstata, and git hooks:

```bash
just get-started
```

This installs:

- `uv` for Python environment management
- `Git` for version control
- `GitHub CLI` for interaction with GitHub
- `Quarto` for reports and presentations
- `panache` for Markdown and Quarto formatting and linting
- Python virtual environment with `nbstata` (run Stata in VS Code/Jupyter)
- Stata packages from `.config/stata/stata_requirements.txt`

After installation, verify your setup:

```bash
just stata-check-installation
```

### VS Code Integration with nbstata

For interactive Stata execution in VS Code (similar to Ctrl+D workflow):

1. Install the
   [vscode-stata](https://marketplace.visualstudio.com/items?itemName=kylebutts.vscode-stata)
   extension
2. Test with demo files in `examples/demo/`
3. Select the nbstata kernel at `.venv/Scripts/python.exe` (Windows) or
   `.venv/bin/python` (macOS/Linux)

See the [nbstata User Guide](https://hugetim.github.io/nbstata/user_guide.html) for
details.

### Dependency Tracking with scons (Advanced)

For large projects where full rebuilds take >5 minutes, use `scons` to only rebuild
changed files:

```bash
just stata-build        # Build with dependency tracking
just stata-data         # Build only the data pipelines (cleaning + construct)
just stata-analysis     # Build only the analysis
just stata-clean        # Clean all outputs

# Or call scons directly for a single pipeline or round
scons cleaning          # Cleaning only
scons construct         # Construct only
scons tables figures    # Analysis outputs only
scons clean-baseline    # Only the baseline round's cleaning
```

The `SConstruct` file defines dependencies between do-files and their outputs. When you
modify `00_cleaning/01_baseline/03_income.do`, scons rebuilds that module, the merge
that depends on it, and everything downstream, but leaves the other modules alone.

> [!NOTE]
> For most projects, the simple `run.do` approach is sufficient. Only adopt scons if you
> have genuinely slow builds that would benefit from incremental rebuilding.

----------------------------------------------------------------------------------------

## Best Practices Built In

### Workflow Features

- **IPA Data Standards**: Follows IPA Data Cleaning Guide and Stata coding best
  practices
- **Defensive programming**: Uses assert statements and quality checks throughout
- **Extended missing values**: Implements IPA's .d/.o/.n/.r/.s conventions
- **Reproducible package management**: Requirements-based Stata package installation
- **Comprehensive logging**: All Stata runs generate detailed log files
- **Publication-ready outputs**: Tables in LaTeX format, figures in PDF

### Stata Package Management

```bash
# Install all required packages from requirements file
just stata-install-packages
```

Packages are listed in `.config/stata/stata_requirements.txt`.

### Code Quality with the Stata linter

Checks your do-files against the [DIME Analytics Stata Style
Guide](https://worldbank.github.io/dime-data-handbook/coding.html). The command is
`lint`, which ships with the `repkit` package installed by `just stata-setup`.

```bash
just stata-check-linter                           # Is the linter ready to run?
just lint-stata                                   # Lint every do-file folder
just lint-stata-file scripts/00_cleaning/01_baseline/03_income.do   # Lint one file
```

Reports are saved as `logs/lint_<folder>.xlsx`, one per folder.

> [!NOTE]
> `lint` is a Python program behind a Stata command, so it needs `pandas` and
> `openpyxl`. Both are in the project's `uv` environment, and
> `.config/stata/lint_project.do` points Stata at it. If the linter complains about a
> missing package, run `uv sync`.

### IPA Visualizations (for IPA Staff)

```stata
net install github, from("https://haghish.github.io/github/")
github install PovertyAction/ipaplots
```

The template automatically uses IPA branding when `ipaplots` is available.

----------------------------------------------------------------------------------------

## Troubleshooting

**Command not found errors:**

- Verify Stata path in `.env` file
- Ensure quotes around paths with spaces (Windows)

**Permission errors (macOS/Linux):**

- Check file permissions on Stata executable

**Batch mode issues:**

- Ensure your Stata license supports batch processing

## Contributing and Pull Requests

The repository has four pull request templates: code fix / maintenance (the default),
data cleaning, analysis, and programs.
[.github/CONTRIBUTING.md](.github/CONTRIBUTING.md) explains how to choose one, what to
run before requesting review, what human and AI reviewers check, and how reviewers
report test results. [.github/PR_GUIDELINES.md](.github/PR_GUIDELINES.md) explains how
to write the PR description, for people and AI agents.

----------------------------------------------------------------------------------------

## Acknowledgments and References

This template builds upon established best practices and tools from the development
economics and data science communities:

### Primary Guidelines and Standards

- **IPA Data Cleaning Guide**
  ([Website](https://data.poverty-action.org/data-cleaning/)): Comprehensive guide for
  data cleaning best practices
  - Organization: Innovations for Poverty Action (IPA)
  - Covers: Raw data management, variable management, dataset documentation, data
    aggregation

- **IPA Stata Tutorials** ([Website](https://data.poverty-action.org/software/stata/)):
  Stata coding standards and best practices
  - Organization: Innovations for Poverty Action (IPA)
  - Covers: Stata syntax, data processing, coding standards

- **Data Carpentry Stata Economics**
  ([Website](https://datacarpentry.github.io/stata-economics/)): Research-grade Stata
  programming curriculum
  - Organization: Data Carpentry
  - Covers: Data exploration, quality assessment, transformation, combination,
    programming, loops, advanced techniques
  - License: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

### Core Dependencies

- **ipaplots** ([GitHub](https://github.com/PovertyAction/ipaplots)): IPA-branded Stata
  graphing scheme
  - Authors: Ronny Condor, Kelly Montaño (IPA Peru)
  - Organization: Innovations for Poverty Action
  - Features: Professional visualization theme with IPA branding

- (Optional) **statacons** ([GitHub](https://github.com/bquistorff/statacons) \|
  [Documentation](https://bquistorff.github.io/statacons/)): Python package for managing
  Stata workflows
  - Authors: Brian Quistorff and colleagues
  - License: [MIT License](https://github.com/bquistorff/statacons/blob/main/LICENSE)

### Coding Standards and Best Practices

- **Sean Higgins Stata Guide** ([GitHub](https://github.com/skhiggins/Stata_guide)):
  Comprehensive coding style and workflow recommendations
  - Author: Sean Higgins
  - License: Creative Commons

- **DIME Analytics Data Handbook**
  ([Website](https://worldbank.github.io/dime-data-handbook/coding.html)): World Bank
  DIME team coding standards
  - Organization: World Bank Development Impact Evaluation (DIME)
  - License: [MIT
    License](https://github.com/worldbank/dime-data-handbook/blob/main/LICENSE)

- **World Bank Reproducible Research Repository**
  ([GitHub](https://github.com/worldbank/wb-reproducible-research-repository)):
  Guidelines for reproducible research
  - Organization: World Bank
  - License: [Mozilla Public License
    2.0](https://github.com/worldbank/wb-reproducible-research-repository/blob/main/LICENSE)

- **Code and Data for the Social Sciences: A Practitioner's Guide**
  ([Website](https://web.stanford.edu/~gentzkow/research/CodeAndData.pdf)): Stata coding
  style guide
  - Authors: Matthew Gentzkow and Jesse M. Shapiro
  - Copyright (c) 2014, Matthew Gentzkow and Jesse M. Shapiro.

### Development Tools

- **uv** ([Documentation](https://docs.astral.sh/uv/)): Fast Python package installer
  and resolver
- **Just** ([GitHub](https://github.com/casey/just)): Command runner for development
  tasks
- **Quarto** ([Website](https://quarto.org/)): Scientific and technical publishing
  system

### Advance Workflow with SCons

#### **Automated Build System (Recommended)** - `SConstruct`

```bash
just stata-full     # Complete pipeline with build system
# OR use scons directly:
scons              # Builds entire analysis pipeline
scons data         # Builds only data cleaning/preparation
scons analysis     # Builds only analysis outputs
scons figures      # Builds only figures
scons -c           # Clean all outputs
```

## License

This template is released under the MIT License. See [LICENSE](LICENSE) for details.

While this template is MIT licensed, please respect the licenses of the constituent
tools and respect the intellectual contributions of the referenced guides and best
practices.
