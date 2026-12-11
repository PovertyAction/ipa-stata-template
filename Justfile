# ==============================================================================
# IPA Stata Template - Justfile
# ==============================================================================
#
# Quick reference:
#   just get-started           - Setup project environment
#   just stata-setup           - One-time Stata setup (install setroot + packages)
#   just stata-run             - Run the full analysis pipeline
#   just stata-script <path>   - Run one file, e.g. 00_cleaning/01_baseline/03_income
#   just stata-config          - Show Stata configuration
#   just                       - List all available commands
# ==============================================================================

set windows-shell := ["powershell.exe", "-NoLogo", "-Command"]
set dotenv-load

# Scripts print non-ASCII; Windows consoles need UTF-8.
export PYTHONUTF8 := "1"

# Configuration variables

venv_dir := ".venv"
python := venv_dir + if os_family() == "windows" { "/Scripts/python.exe" } else { "/bin/python3" }

# Stata configuration - loads from .env file or uses defaults

stata_cmd := env_var_or_default("STATA_CMD", "stata-se")
stata_edition := env_var_or_default("STATA_EDITION", "se")
stata_mode := env_var_or_default("STATA_MODE", "-e")
stata_options := env_var_or_default("STATA_OPTIONS", "")

# List available recipes
[private]
default:
    @just --list

# ==============================================================================
# ESSENTIAL COMMANDS - Start here
# ==============================================================================

# Display system information
[group("setup")]
system-info:
    @echo "CPU architecture: {{ arch() }}"
    @echo "Operating system type: {{ os_family() }}"
    @echo "Stata command: {{ stata_cmd }}"
    @echo "Stata options: {{ stata_options }}"

# Remove the virtual environment and tool caches
[group("setup")]
[unix]
clean:
    rm -rf .venv .pytest_cache .ruff_cache

# Remove the virtual environment and tool caches
[group("setup")]
[windows]
clean:
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue .venv, .pytest_cache, .ruff_cache

# Install required system tools, build the environment, install Stata packages
[group("setup")]
get-started: pre-install setup stata-install-packages
    @echo "Project setup complete! Virtual environment created and Stata packages installed."
    @echo "To start working, activate the virtual environment:"
    @echo "{{ if os_family() == "windows" { ".venv\\Scripts\\activate" } else { "source .venv/bin/activate" } }}"

# Lockfile only: pyproject.toml lower bounds stay put (uv can't bump them).
# Upgrade Python and hook versions, then lint and test
[group("setup")]
update-reqs:
    uv lock --upgrade
    uv sync
    uv run prek autoupdate
    just check
    just test

# Install Python dependencies, configure nbstata, install git hooks, create .env
[group("setup")]
setup:
    uv sync
    uv run python -m nbstata.install --sys-prefix --conf-file
    uv run python -c "import re;from pathlib import Path;c=Path('.venv/etc/nbstata.conf');d=str(Path(r'{{ stata_cmd }}').parent);e='{{ stata_edition }}';t=re.sub(r'^stata_dir =.*$',lambda m:'stata_dir = '+d,c.read_text(),flags=re.MULTILINE);c.write_text(re.sub(r'^edition =.*$',lambda m:'edition = '+e,t,flags=re.MULTILINE))"
    uv run prek install
    uv run python -c "import pathlib, shutil; p = pathlib.Path('.env'); p.exists() or shutil.copy('.env.example', p)"

# Show Stata configuration
[group("stata")]
stata-config:
    @echo "=== STATA CONFIGURATION ==="
    @echo "Command: {{ stata_cmd }}"
    @echo "Mode: {{ stata_mode }}"
    @echo "Options: {{ stata_options }}"
    @echo ""
    @echo "To customize, copy .env.example to .env and modify STATA_* variables"

# Run an individual Stata do-file
[group("stata")]
[windows]
stata-do dofile:
    @echo "Running Stata do file..."
    @Start-Process -FilePath "{{ stata_cmd }}" -ArgumentList '{{ stata_mode }}', 'do', '{{ dofile }}' -Wait -NoNewWindow

# Run an individual Stata do-file
[group("stata")]
[unix]
stata-do dofile:
    @echo "Running Stata do file..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "{{ dofile }}"

# Run traditional Stata master do-file (the main way to run your analysis)
[group("stata")]
[windows]
stata-run:
    @$p = Start-Process -FilePath "{{ stata_cmd }}" -ArgumentList '{{ stata_mode }}', 'do', 'scripts/run.do' -Wait -NoNewWindow -PassThru ; $log = Get-Content logs/run.log -Tail 40 ; $log ; if ($log -match '^\s*r\(\d+\);') { exit 1 } ; if ($p.ExitCode -ne 0) { exit $p.ExitCode }

# Run traditional Stata master do-file (the main way to run your analysis)
[group("stata")]
[unix]
stata-run:
    @echo "Running Stata analysis pipeline..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do"
    @echo "Pipeline finished. Check the log file: logs/run.log"


# Run the cleaning pipeline only (raw -> clean, one topic module at a time)
# Optionally pass a single round: just stata-clean-data baseline
[group("stata")]
[windows]
stata-clean-data round="":
    @echo "Running cleaning pipeline {{ round }}..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "00_cleaning/00_master_cleaning" "{{ round }}"

# Run the cleaning pipeline only (raw -> clean, one topic module at a time)
[group("stata")]
[unix]
stata-clean-data round="":
    @echo "Running cleaning pipeline {{ round }}..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "00_cleaning/00_master_cleaning" "{{ round }}"

# Run the construct pipeline only (clean rounds -> panel -> analysis data)
[group("stata")]
[windows]
stata-construct:
    @echo "Running construct pipeline..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "01_construct/00_master_construct"

# Run the construct pipeline only (clean rounds -> panel -> analysis data)
[group("stata")]
[unix]
stata-construct:
    @echo "Running construct pipeline..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "01_construct/00_master_construct"

# Run the analysis pipeline only (analysis data -> warehouse -> tables and figures)
[group("stata")]
[windows]
stata-analyse:
    @echo "Running analysis pipeline..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "02_analysis/00_master_analysis"

# Run the analysis pipeline only (analysis data -> warehouse -> tables and figures)
[group("stata")]
[unix]
stata-analyse:
    @echo "Running analysis pipeline..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "02_analysis/00_master_analysis"

# Run one-time project setup (install setroot and packages)
[group("stata")]
[windows]
stata-setup: setup
    @echo "Running one-time project setup..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "setup.do"

# Run one-time project setup (install setroot and packages)
[group("stata")]
[unix]
stata-setup: setup
    @echo "Running one-time project setup..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "setup.do"

# Run a single analysis script via the runner
# (e.g. just stata-script 00_cleaning/01_baseline/03_income)
[group("stata")]
[windows]
stata-script script:
    @echo "Running script: {{ script }}"
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "{{ script }}"

# Run a single analysis script via the runner
# (e.g. just stata-script 00_cleaning/01_baseline/03_income)
[group("stata")]
[unix]
stata-script script:
    @echo "Running script: {{ script }}"
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "{{ script }}"

# ==============================================================================
# SETUP & INSTALLATION
# ==============================================================================

# Check Stata installation and version
[group("setup")]
[windows]
stata-check-installation: stata-config
    @echo "Checking Stata installation..."
    @'display "Stata version: " c(version)', 'display "Stata flavor: " c(flavor)', 'display "Stata edition: " c(edition_real)', 'display "System: " c(os) " " c(machine_type)' | Set-Content "_stata_check.do"
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "_stata_check.do"
    @Start-Sleep -Seconds 2
    @Get-Content "_stata_check.log" | Select-String -Pattern "^Stata (version|flavor|edition)|^System:"
    @Remove-Item "_stata_check.do", "_stata_check.log" -ErrorAction SilentlyContinue; $null

# Check Stata installation and version
[group("setup")]
[unix]
stata-check-installation: stata-config
    @echo "Checking Stata installation..."
    @"{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} "display \"Stata version: \" c(version); display \"Stata flavor: \" c(flavor); display \"Stata edition: \" c(edition_real); display \"System: \" c(os) \" \" c(machine_type)"

# Install Stata packages from requirements file
[group("setup")]
[windows]
stata-install-packages: stata-check-installation
    @echo "Installing Stata packages from requirements..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do ".config/stata/install_packages.do"
    @echo "Check Stata installation..."

# Install Stata packages from requirements file
[group("setup")]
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
[group("develop")]
lab:
    uv run jupyter lab

# Preview the Quarto project
[group("develop")]
preview-docs:
    quarto preview

# Render the Quarto project
[group("develop")]
build-docs:
    quarto render

# ==============================================================================
# DOCUMENTATION & REPORTS
# ==============================================================================

# Render analysis report with Stata outputs
[group("report")]
render-report path:
    @echo "Rendering analysis report..."
    quarto render {{ path }}

# Render report as html
[group("report")]
render-html path:
    @echo "Rendering analysis report as HTML..."
    quarto render {{ path }} --to html

# Render report as PDF
[group("report")]
render-pdf path:
    @echo "Rendering analysis report as PDF..."
    quarto render {{ path }} --to typst

# Render report as DOCX (Word)
[group("report")]
render-docx path:
    @echo "Rendering analysis report as DOCX..."
    quarto render {{ path }} --to docx
    @echo "Adding custom cover page..."
    uv run python reports/merge_cover_page.py

# Preview analysis report
[group("report")]
preview-report path:
    quarto preview {{ path }}

# Convert PDF figures to PNG for DOCX compatibility
[group("report")]
convert-figures:
    @echo "Converting PDF figures to PNG..."
    uv run python reports/convert_figures.py

# ==============================================================================
# CODE QUALITY & FORMATTING
# ==============================================================================

# Lint, type-check and format-check Python, markdown and Quarto (no changes)
[group("check")]
lint:
    uv run ruff check
    uv run ruff format --check
    uv run ty check
    uv run panache format --check .
    uv run panache lint .

# Format Python, markdown and Quarto files
[group("check")]
fmt:
    uv run ruff check --fix
    uv run ruff format
    uv run panache format .

# Lint Stata code with stata_linter
[group("check")]
[windows]
lint-stata:
    @echo "Linting Stata do-files..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} "stata_linter, path(scripts) excel(logs/stata_linter_report.xlsx) replace"
    @echo "Stata linting report saved to: logs/stata_linter_report.xlsx"

# Lint Stata code with stata_linter
[group("check")]
[unix]
lint-stata:
    @echo "Linting Stata do-files..."
    @"{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} "stata_linter, path(scripts) excel(logs/stata_linter_report.xlsx) replace"
    @echo "Stata linting report saved to: logs/stata_linter_report.xlsx"

# Lint specific Stata file
[group("check")]
[windows]
lint-stata-file f:
    @echo "Linting Stata file: {{ f }}"
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} "stata_linter, path({{ f }}) excel(logs/stata_linter_{{ file_stem(f) }}.xlsx) replace"

# Lint specific Stata file
[group("check")]
[unix]
lint-stata-file f:
    @echo "Linting Stata file: {{ f }}"
    @"{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} "stata_linter, path({{ f }}) excel(logs/stata_linter_{{ file_stem(f) }}.xlsx) replace"

# Check if stata_linter is installed and provide installation instructions
[group("check")]
[windows]
stata-check-linter:
    @echo "Checking for stata_linter installation..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} "capture which stata_linter; if _rc != 0 { di as error `\"stata_linter not installed`\"; di `\"Install with: just stata-install-packages`\" } else { di as result `\"stata_linter is installed and ready to use!`\" }"

# Check if stata_linter is installed and provide installation instructions
[group("check")]
[unix]
stata-check-linter:
    @echo "Checking for stata_linter installation..."
    @"{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} "capture which stata_linter; if _rc != 0 { di as error \"stata_linter not installed\"; di \"Install with: just stata-install-packages\" } else { di as result \"stata_linter is installed and ready to use!\" }"

# Run the test suite
[group("check")]
test *args:
    uv run pytest {{ args }}

# Run all git hooks against all files (no Stata needed)
[group("check")]
check:
    uv run prek run --all-files

# ==============================================================================
# ADVANCED - Dependency tracking with scons
# For large projects where rebuild time matters (>5 min builds)
# Only use if your full pipeline is genuinely slow
# ==============================================================================

# Run Stata analysis using statacons (rebuilds only changed files)
[group("scons")]
stata-build:
    uv run scons

# Build only the data pipeline
[group("scons")]
stata-data:
    uv run scons data

# Build only the analysis tables
[group("scons")]
stata-analysis:
    uv run scons analysis

# Build only the figures
[group("scons")]
stata-figures:
    uv run scons figures

# Clean Stata outputs (preserves .gitkeep files)
[group("scons")]
stata-clean:
    uv run scons -c

# Quick data check - show basic info about analysis data
[group("scons")]
data-info:
    uv run scons data
    @echo "Analysis data created. Check logs/ for data cleaning logs."

# Run data quality checks
[group("stata")]
[windows]
data-check:
    @echo "Running data quality checks..."
    @& "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "00_cleaning/00_master_cleaning"
    @echo "Check logs/cleaning_<round>.log for results"

# Run data quality checks
[group("stata")]
[unix]
data-check:
    @echo "Running data quality checks..."
    "{{ stata_cmd }}" {{ stata_options }} {{ stata_mode }} do "scripts/run.do" "00_cleaning/00_master_cleaning"
    @echo "Check logs/cleaning_<round>.log for results"

# Generate only tables (no figures)
[group("scons")]
stata-tables:
    uv run scons analysis

# Comprehensive analysis pipeline with status updates
[group("scons")]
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

# Show available commands
[group("setup")]
help:
    @just --list

# ==============================================================================
# PLATFORM-SPECIFIC INSTALLATION (called by get-started)
# ==============================================================================

# Install required system tools
[group("setup")]
[windows]
pre-install:
    winget install astral-sh.uv Git.Git GitHub.cli Posit.Quarto

# Install required system tools
[group("setup")]
[linux]
pre-install:
    brew install uv gh

# Install required system tools
[group("setup")]
[macos]
pre-install:
    brew install uv gh
    brew install --cask quarto
