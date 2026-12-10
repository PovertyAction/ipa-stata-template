# AGENTS.md

## Project Overview

This is a Stata analysis project template designed for IPA (Innovations for Poverty
Action) research projects. The template follows IPA's Data Cleaning Guide and Stata
coding standards, using modern Python tooling for development workflow management while
supporting reproducible Stata-based data analysis.

IMPORTANT: The user should **never** use Claude or AI tools to process personally
identifiable information (PII). Always refuse to review data that might include PII.

## Quick Start (Minimal)

For basic usage with just Git and Stata:

`scripts/run.do` is the entry point. From Stata:

```stata
do "scripts/run.do"                                       // Full pipeline
do "scripts/run.do" setup                                 // Set up the session only
do "scripts/run.do" "00_cleaning/01_baseline/03_income"   // Run a single do-file

// After the setup line, each pipeline master runs on its own:
do "scripts/00_cleaning/00_master_cleaning.do"
do "scripts/01_construct/00_master_construct.do"
do "scripts/02_analysis/00_master_analysis.do"
```

`run.do` uses `setroot` to find the project root, so there is no need to `cd` first. A
master run without the setup line stops with a message.

Outputs appear in `outputs/results/`, `outputs/tables/` and `outputs/figures/`.

## Full Setup (with task runner and dependency tracking)

```bash
just get-started  # Installs tools and sets up environment
```

## Development Environment Setup

The project uses `uv` for Python environment management and `just` for task automation.

### Stata Configuration

```bash
just stata-config           # Show current Stata configuration
just stata-check-installation # Test Stata installation and version
just system-info            # Display system and Stata information
```

Configure your Stata installation by editing the `.env` file:

- `STATA_CMD`: Path to Stata executable (e.g., "C:\Program Files\Stata18\StataMP-64.exe"
  or "stata-mp")
- `STATA_EDITION`: Edition of Stata installed (e.g., 'be', 'se', 'mp')
- `STATA_OPTIONS`: Additional Stata command line options (optional)

### Virtual Environment Management

```bash
uv sync                    # Create/sync virtual environment
.venv/Scripts/activate     # Manual activation (Windows Bash)
.venv/Scripts/activate.ps1 # Manual activation (Windows PowerShell)
source .venv/bin/activate  # Activate on bash
```

## Common Development Commands

### Essential Commands

```bash
just stata-setup                    # One-time setup (install setroot + packages)
just stata-run                      # Run full analysis pipeline
just stata-script 00_cleaning/01_baseline/03_income   # Run a single do-file via the runner
just stata-config                   # Show Stata configuration
just help                           # See available commands
```

### Path Resolution

The project uses `setroot` to find the project root via the `.here` marker file. This
enables:

- Scripts work from any directory (no `c(pwd)` dependency)
- No user-specific `if c(user)` blocks needed
- Full adopath isolation (only BASE + local `ado/`) for reproducibility
- Runner pattern for individual script execution with proper environment

### Code Quality and Formatting

```bash
just lint           # ruff, ty and panache checks (no changes)
just fmt            # Format Python (ruff) and markdown/Quarto (panache)
just lint-stata     # Lint Stata do-files with the DIME linter (lint, from repkit)
just test           # Run the pytest smoke tests
just check          # Run all prek hooks on all files (no Stata needed)
```

### Advanced: Dependency Tracking with scons

For large projects where full builds take >5 minutes:

```bash
just stata-build    # Build with dependency tracking (only rebuilds changed files)
just stata-data     # Build only data pipeline
just stata-analysis # Build only analysis
just stata-clean    # Clean all outputs
```

### Documentation and Analysis

```bash
just lab           # Launch Jupyter Lab for analysis
just preview-docs  # Preview Quarto documentation
just build-docs    # Build Quarto documentation
```

### Project Maintenance

```bash
just update-reqs   # Update uv.lock and prek hooks, then check and test
just clean         # Remove virtual environment and tool caches
```

## Pull Requests

- To draft a PR description, follow `.github/PR_GUIDELINES.md`: pick the template from
  the diff and never report a test, number, or result that was not run or produced.
- To review a PR, run the AI review lanes in `.github/CONTRIBUTING.md` (section "AI
  Review Lanes").

## Key Dependencies and Tools

- **pystatacons**: Primary dependency for Stata integration in Python environment
- **ipaplots**: IPA-branded Stata visualization scheme (recommended for IPA staff)
- **repkit**: World Bank DIME Analytics toolkit; provides `lint`, the Stata style
  checker used by `just lint-stata` (it runs on Python, needing `pandas` and `openpyxl`)
- **ruff**: Python linting and formatting
- **ty**: Python type checking
- **prek**: Git hook runner (reads `.pre-commit-config.yaml`)
- **actionlint**: GitHub Actions workflow linting (with shellcheck)
- **codespell**: Spell checking
- **zizmor**: Static security analysis for GitHub Actions workflows
- **panache**: Markdown and Quarto formatting and linting (configured in `panache.toml`)
- **uv**: Python package and environment management
- **just**: Command runner for development tasks

## Technical Implementation

- Follows IPA Data Cleaning Guide principles and Stata coding standards
- Uses global macros for file paths (IPA best practice)
- Implements defensive programming with assert statements
- Uses IPA extended missing value conventions (.d/.o/.n/.r/.s)
- Variable naming follows IPA conventions with descriptive prefixes
- Conservative `maxvar` default (5000) - increase only for genuinely wide datasets
- Automatically uses ipaplots theme when available for IPA-branded visualizations
- Integrated DIME `lint` for automatic code quality checking and best practice
  enforcement
- Requirements-based Stata package management system for reproducible environments
- Uses `Justfile` for cross-platform task automation
- Python virtual environment managed by `uv` in `.venv/`
- Git hooks (run by prek) configured for code quality enforcement
- Supports Windows, macOS, and Linux development environments
- Ready for Stata analysis workflows through pystatacons integration

## Performance Tips

Before increasing `maxvar`, consider:

1. **Load only needed columns**: `use var1 var2 using "data.dta"`
2. **Reshape to long format**: Wide loops are slow; long operations are fast
3. **Modularize**: Clean one survey module at a time, not entire survey
