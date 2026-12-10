# ==============================================================================
# IPA Stata Template - Justfile
# ==============================================================================
#
# Quick reference:
#   just get-started           - Setup project environment
#   just stata-setup           - One-time Stata setup (install setroot + packages)
#   just stata-run             - Run the full project (all three pipelines)
#   just stata-clean-data      - Run the cleaning pipeline only
#   just stata-construct       - Run the construct pipeline only
#   just stata-analyse         - Run the analysis pipeline only
#   just stata-script <path>   - Run one file, e.g. 00_cleaning/01_baseline/03_income
#   just stata-config          - Show Stata configuration
#   just help                  - Show available commands
#
# For full command list: just --list
# ==============================================================================

set windows-shell := ["powershell.exe", "-NoLogo", "-Command"]
set dotenv-load := true

# Configuration variables

venv_dir := ".venv"
python := venv_dir + if os_family() == "windows" { "/Scripts/python.exe" } else { "/bin/python3" }

# Stata configuration - loads from .env file or uses defaults

stata_cmd := env_var_or_default("STATA_CMD", "stata-se")
stata_edition := env_var_or_default("STATA_EDITION", "se")
stata_mode := env_var_or_default("STATA_MODE", "-e")
stata_options := env_var_or_default("STATA_OPTIONS", "")

# ==============================================================================
# ESSENTIAL COMMANDS - Start here
# ==============================================================================

# Display system information
system-info:
    @echo "CPU architecture: {{ arch() }}"
    @echo "Operating system type: {{ os_family() }}"
    @echo "Stata command: {{ stata_cmd }}"
    @echo "Stata options: {{ stata_options }}"

# Clean venv
clean:
    rm -rf .venv

# Setup environment
get-started: pre-install venv stata-install-packages
    @echo "Project setup complete! Virtual environment created and Stata packages installed."
    @echo "To start working, activate the virtual environment:"
    @echo "{{ if os_family() == "windows" { ".venv\\Scripts\\activate" } else { "source .venv/bin/activate" } }}"

# Update project software versions in requirements
update-reqs:
    uv lock --upgrade
    uv sync
    pre-commit autoupdate

# create virtual environment
venv:
    uv sync
    uv run python -m nbstata.install --sys-prefix --conf-file
    uv run python -c "import re;from pathlib import Path;c=Path('.venv/etc/nbstata.conf');d=str(Path(r'{{ stata_cmd }}').parent);e='{{ stata_edition }}';t=re.sub(r'^stata_dir =.*$',lambda m:'stata_dir = '+d,c.read_text(),flags=re.MULTILINE);c.write_text(re.sub(r'^edition =.*$',lambda m:'edition = '+e,t,flags=re.MULTILINE))"
    uv tool install pre-commit
    uv run pre-commit install

# Show Stata configuration
stata-config:
    @echo "=== STATA CONFIGURATION ==="
    @echo "Command: {{ stata_cmd }}"
    @echo "Mode: {{ stata_mode }}"
    @echo "Options: {{ stata_options }}"
    @echo ""
    @echo "To customize, copy .env-example to .env and modify STATA_* variables"

# Run an individual Stata do-file
[windows]
stata-do dofile:
    @echo "Running Stata do file..."
    @Start-Process -FilePath "{{ stata_cmd }}" -ArgumentList '{{ stata_mode }}', 'do', '{{ dofile }}' -Wait -NoNewWindow

# Run an individual Stata do-file
[unix]
stata-do dofile:
    @echo "Running Stata do file..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "{{ dofile }}"

# Run traditional Stata master do-file (the main way to run your analysis)
[windows]
stata-run:
    @Start-Process -FilePath "{{ stata_cmd }}" -ArgumentList '{{ stata_mode }}', 'do', 'scripts/run.do' -Wait -NoNewWindow -PassThru ; $log = Get-Content run.log -Tail 40 ; $log ; if ($p.ExitCode -ne 0) { exit $p.ExitCode } ; if ($log -match '^\s*r\(\d+\);') { exit 1 }

# Run traditional Stata master do-file (the main way to run your analysis)
[unix]
stata-run:
    @echo "Running Stata analysis pipeline..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do"
    @echo "Pipeline running. Check the log file: run.log"

# Run the cleaning pipeline only (raw -> clean, one topic module at a time)
# Optionally pass a single round: just stata-clean-data baseline
[windows]
stata-clean-data round="":
    @echo "Running cleaning pipeline {{ round }}..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "00_cleaning/00_master_cleaning" "{{ round }}"

[unix]
stata-clean-data round="":
    @echo "Running cleaning pipeline {{ round }}..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "00_cleaning/00_master_cleaning" "{{ round }}"

# Run the construct pipeline only (clean rounds -> panel -> analysis data)
[windows]
stata-construct:
    @echo "Running construct pipeline..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "01_construct/00_master_construct"

[unix]
stata-construct:
    @echo "Running construct pipeline..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "01_construct/00_master_construct"

# Run the analysis pipeline only (analysis data -> tables and figures)
[windows]
stata-analyse:
    @echo "Running analysis pipeline..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "02_analysis/00_master_analysis"

[unix]
stata-analyse:
    @echo "Running analysis pipeline..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "02_analysis/00_master_analysis"

# Run one-time project setup (install setroot and packages)
[windows]
stata-setup: venv
    @echo "Running one-time project setup..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "setup.do"

# Run one-time project setup (install setroot and packages)
[unix]
stata-setup: venv
    @echo "Running one-time project setup..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "setup.do"

# Run a specific analysis script via the runner pattern

# Usage: just stata-script 00_cleaning/01_baseline/03_income
[windows]
stata-script script:
    @echo "Running script: {{ script }}"
    @$env:IPA_QUIET='1'; & "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "{{ script }}"

# Run a specific analysis script via the runner pattern

# Usage: just stata-script 00_cleaning/01_baseline/03_income
[unix]
stata-script script:
    @echo "Running script: {{ script }}"
    IPA_QUIET=1 "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "{{ script }}"

# ==============================================================================
# SETUP & INSTALLATION
# ==============================================================================

# Check Stata installation and version
[windows]
stata-check-installation: stata-config
    @echo "Checking Stata installation..."
    @'display "Stata version: " c(version)', 'display "Stata flavor: " c(flavor)', 'display "Stata edition: " c(edition_real)', 'display "System: " c(os) " " c(machine_type)' | Set-Content "_stata_check.do"
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "_stata_check.do"
    @Start-Sleep -Seconds 2
    @Get-Content "_stata_check.log" | Select-String -Pattern "^Stata (version|flavor|edition)|^System:"
    @Remove-Item "_stata_check.do", "_stata_check.log" -ErrorAction SilentlyContinue; $null

# Check Stata installation and version
[unix]
stata-check-installation: stata-config
    @echo "Checking Stata installation..."
    @"{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} "display \"Stata version: \" c(version); display \"Stata flavor: \" c(flavor); display \"Stata edition: \" c(edition_real); display \"System: \" c(os) \" \" c(machine_type)"

# Install Stata packages from requirements file
[windows]
stata-install-packages: stata-check-installation
    @echo "Installing Stata packages from requirements..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do ".config/stata/install_packages.do"
    @echo "Check Stata installation..."

# Install Stata packages from requirements file
[unix]
stata-install-packages: stata-check-installation
    @echo "Installing Stata packages from requirements..."
    @"{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do ".config/stata/install_packages.do"
    @echo "Check Stata installation..."

# ==============================================================================
# ADVANCED - Python/Jupyter integration
# Requires: uv, Python, nbstata setup (run 'just get-started' first)
# ==============================================================================

# Launch Jupyter Lab for interactive analysis
lab:
    uv run jupyter lab

# ==============================================================================
# DOCUMENTATION & REPORTS
# ==============================================================================

# Render analysis report with Stata outputs
render-report path:
    @echo "Rendering analysis report..."
    quarto render {{ path }}

# Render report as html
render-html path:
    @echo "Rendering analysis report as HTML..."
    quarto render {{ path }} --to html

# Render report as PDF
render-pdf path:
    @echo "Rendering analysis report as PDF..."
    quarto render {{ path }} --to typst

# Render report as DOCX (Word)
render-docx path:
    @echo "Rendering analysis report as DOCX..."
    quarto render {{ path }} --to docx
    @echo "Adding custom cover page..."
    uv run python reports/merge_cover_page.py

# Preview analysis report
preview-report path:
    quarto preview {{ path }}

# Convert PDF figures to PNG for DOCX compatibility
convert-figures:
    @echo "Converting PDF figures to PNG..."
    uv run python reports/convert_figures.py

# ==============================================================================
# CODE QUALITY & FORMATTING
# ==============================================================================

# Lint python code
lint-py:
    uv run ruff check

# Format python code
fmt-python:
    uv run ruff format

# Format a single python file, "f"
fmt-py f:
    uv run ruff format {{ f }}

# Format all markdown and config files
fmt-markdown:
    markdownlint-cli2 --config {{ justfile_directory() }}/.markdownlint.yaml "**/*.{md,qmd}" "#.venv" --fix

# Format a single markdown file, "f"
fmt-md f:
    markdownlint-cli2 --config {{ justfile_directory() }}/.markdownlint.yaml {{ f }} --fix

# Check format of all markdown files
fmt-check-markdown:
    markdownlint-cli2 --config {{ justfile_directory() }}/.markdownlint.yaml "**/*.{md,qmd}" "#.venv"

# Lint every project do-file against the DIME Stata Style Guide.
# The work is done by .config/stata/lint_project.do, which lists the folders
# to check (`lint' does not recurse into subfolders) and points Stata at the
# project's Python environment, which is where pandas and openpyxl live.
# Lint Stata code (all pipeline folders)
[windows]
lint-stata:
    @echo "Linting Stata do-files..."
    @$env:IPA_QUIET='1'; Start-Process -FilePath "{{ stata_cmd }}" -ArgumentList '{{ stata_mode }}', 'do', '.config/stata/lint_project.do' -Wait -NoNewWindow
    @echo "Stata linting reports saved to: logs/lint_*.xlsx"

# Lint every project do-file against the DIME Stata Style Guide.
# See the comment on the Windows recipe above.
# Lint Stata code (all pipeline folders)
[unix]
lint-stata:
    @echo "Linting Stata do-files..."
    @IPA_QUIET=1 "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do ".config/stata/lint_project.do"
    @echo "Stata linting reports saved to: logs/lint_*.xlsx"

# Lint specific Stata file
[windows]
lint-stata-file f:
    @echo "Linting Stata file: {{ f }}"
    @$env:IPA_QUIET='1'; Start-Process -FilePath "{{ stata_cmd }}" -ArgumentList '{{ stata_mode }}', 'do', '.config/stata/lint_project.do', '{{ f }}' -Wait -NoNewWindow

# Lint specific Stata file
[unix]
lint-stata-file f:
    @echo "Linting Stata file: {{ f }}"
    @IPA_QUIET=1 "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do ".config/stata/lint_project.do" "{{ f }}"

# Check if the Stata linter is installed and provide installation instructions
[windows]
stata-check-linter:
    @echo "Checking for the Stata linter (lint, from repkit)..."
    @$env:IPA_QUIET='1'; Start-Process -FilePath "{{ stata_cmd }}" -ArgumentList '{{ stata_mode }}', 'do', '.config/stata/check_linter.do' -Wait -NoNewWindow
    @Get-Content check_linter.log | Where-Object { $_ -notmatch '^(\.|>|\s*\d+\.)' }

# Check if the Stata linter is installed and provide installation instructions
[unix]
stata-check-linter:
    @echo "Checking for the Stata linter (lint, from repkit)..."
    @IPA_QUIET=1 "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do ".config/stata/check_linter.do"
    @grep -vE '^(\.|>|[[:space:]]*[0-9]+\.)' check_linter.log

fmt-all: lint-py fmt-python fmt-markdown lint-stata

# ==============================================================================
# ADVANCED - Dependency tracking with scons
# For large projects where rebuild time matters (>5 min builds)
# Only use if your full pipeline is genuinely slow
# ==============================================================================

# Run Stata analysis using statacons (rebuilds only changed files)
stata-build:
    uv run scons

# Run specific Stata analysis targets
stata-data:
    uv run scons data

stata-analysis:
    uv run scons analysis

stata-figures:
    uv run scons figures

# Clean Stata outputs (preserves .gitkeep files)
stata-clean:
    uv run scons -c

# Quick data check - show basic info about analysis data
data-info:
    uv run scons data
    @echo "Analysis data created. Check logs/ for data cleaning logs."

# Run data quality checks (runs the cleaning pipeline)
[windows]
data-check:
    @echo "Running data quality checks..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "00_cleaning/00_master_cleaning"
    @echo "Check logs/cleaning_<round>.log for results"

# Run data quality checks (runs the cleaning pipeline)
[unix]
data-check:
    @echo "Running data quality checks..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "00_cleaning/00_master_cleaning"
    @echo "Check logs/cleaning_<round>.log for results"

# Generate only tables (no figures)
stata-tables:
    uv run scons analysis

# Comprehensive analysis pipeline with status updates
stata-full:
    @echo "Starting full Stata analysis pipeline..."
    @echo "Step 1: Data cleaning and preparation"
    uv run scons data
    @echo "Step 2: Analysis and tables"
    uv run scons analysis
    @echo "Step 3: Figures and visualizations"
    uv run scons figures
    @echo "Analysis complete! Check outputs/ for results"

# ==============================================================================
# HELP & UTILITIES
# ==============================================================================

# Enhanced help with better organization
help:
    @echo "=== PROJECT COMMANDS ==="
    @echo "just get-started          - Initial setup (install tools + create venv)"
    @echo "just stata-setup          - One-time Stata setup (install setroot + packages)"
    @echo "just stata-config         - Show Stata configuration"
    @echo "just system-info          - Display system information"
    @echo ""
    @echo "=== STATA ANALYSIS ==="
    @echo "just stata-run            - Run the full project (all three pipelines)"
    @echo "just stata-clean-data     - Cleaning pipeline only (raw -> clean, per round)"
    @echo "just stata-construct      - Construct pipeline only (clean -> analysis data)"
    @echo "just stata-analyse        - Analysis pipeline only (tables and figures)"
    @echo "just stata-script <path>  - Run one file, e.g. 00_cleaning/01_baseline/03_income"
    @echo "just stata-do <file>      - Run any do-file directly"
    @echo ""
    @echo "=== ADVANCED (scons) ==="
    @echo "just stata-full           - Complete Stata analysis with dependency tracking"
    @echo "just stata-build          - Build with scons (only rebuilds changed files)"
    @echo ""
    @echo "For complete command list, see: just --list"

# Run pre-commit hooks
pre-commit-run:
    pre-commit run

# ==============================================================================
# PLATFORM-SPECIFIC INSTALLATION (called by get-started)
# ==============================================================================

[windows]
pre-install:
    winget install astral-sh.uv Git.Git GitHub.cli Posit.Quarto OpenJS.NodeJS
    npm install -g markdownlint-cli2

[linux]
pre-install:
    brew install uv gh markdownlint-cli2

[macos]
pre-install:
    brew install uv gh markdownlint-cli2
    brew install --cask quarto
