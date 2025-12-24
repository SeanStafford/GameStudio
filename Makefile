#################################################################################
# GLOBALS                                                                       #
#################################################################################

PROJECT_NAME = mygames
PYTHON_VERSION = 3.9
PYTHON_INTERPRETER = python3

#################################################################################
# INSTALLATION COMMANDS                                                         #
#################################################################################

## Create virtual environment (if it doesn't exist)
.PHONY: venv
venv:
	@if [ ! -d ".venv" ]; then \
		echo "Creating virtual environment..."; \
		$(PYTHON_INTERPRETER) -m venv .venv; \
		echo ">>> Virtual environment created at .venv"; \
		echo ">>> Activate with: source .venv/bin/activate"; \
	else \
		echo ">>> Virtual environment already exists at .venv"; \
	fi

## Install Python dependencies
.PHONY: install
install: venv
	.venv/bin/pip install -e .
	@echo ">>> Dependencies installed."

#################################################################################
# CODE HYGIENE COMMANDS                                                         #
#################################################################################

## Delete all compiled Python files and caches
.PHONY: clean
clean:
	find . -type f -name "*.py[co]" -delete
	find . -type d -name "__pycache__" -delete
	find . -type d -name ".ruff_cache" -exec rm -rf {} +
	@echo ">>> Cleaned Python cache files"

## Lint code using ruff (use `make format` to auto-fix)
## Usage: make lint [DIR=path/to/dir]
.PHONY: lint
lint:
	@DIR=$${DIR:-mygames}; \
	ruff check $$DIR; \
	ruff format --check $$DIR; \
	echo ">>> Linting complete ($$DIR)"

## Format source code with ruff
## Usage: make format [DIR=path/to/dir]
.PHONY: format
format:
	@DIR=$${DIR:-mygames}; \
	ruff check --select I --fix $$DIR; \
	ruff format $$DIR; \
	echo ">>> Code formatted ($$DIR)"

#################################################################################
# GAME RUNNING COMMANDS                                                         #
#################################################################################

## Run a game script (Usage: make run GAME=script_name)
.PHONY: run
run:
	@if [ -z "$(GAME)" ]; then \
		echo "Usage: make run GAME=script_name"; \
		echo "Available games:"; \
		ls -1 scripts/*.py 2>/dev/null | xargs -I{} basename {} .py || echo "  (none yet)"; \
	else \
		.venv/bin/python scripts/$(GAME).py; \
	fi

#################################################################################
# UTILITY COMMANDS                                                              #
#################################################################################

## Show recently modified files
## Usage: make recent [DIR=path/to/dir]
.PHONY: recent
recent:
	@DIR=$${DIR:-.}; \
	find $$DIR -type f -not -path '*/\.*' -not -path '*/__pycache__/*' -not -path '*/.venv/*' -printf '%T@ %p\n' | sort -n | tail -20 | perl -MTime::Piece -MTime::Seconds -nE 'chomp; ($$t, $$f) = split / /, $$_, 2; $$now = time; $$diff = $$now - int($$t); if ($$diff < 60) { $$ago = sprintf "%ds ago", $$diff } elsif ($$diff < 3600) { $$ago = sprintf "%dm ago", $$diff/60 } elsif ($$diff < 86400) { $$ago = sprintf "%dh ago", $$diff/3600 } else { $$ago = sprintf "%dd ago", $$diff/86400 } printf "%-12s %s\n", $$ago, $$f'

## Show frequency of conventional commit types
.PHONY: commit-stats
commit-stats:
	@echo "Commit type frequency:"
	@git log --oneline | grep -oP '(?<=^[0-9a-f]{7} )[^:]+' | sort | uniq -c | sort -rn

## Stop tracking changes to notebooks (for local experimentation)
.PHONY: ignore-notebooks
ignore-notebooks:
	@git ls-files 'notebooks/*.ipynb' | xargs -r git update-index --assume-unchanged
	@echo ">>> Notebooks marked as unchanged (local changes will be ignored)"
	@echo ">>> Ignored files:"
	@git ls-files notebooks/ -v | grep '^h'

## Resume tracking changes to notebooks
.PHONY: track-notebooks
track-notebooks:
	@git ls-files 'notebooks/*.ipynb' | xargs -r git update-index --no-assume-unchanged
	@echo ">>> Notebooks tracking resumed"
	@echo ">>> Currently ignored files:"
	@git ls-files notebooks/ -v | grep '^h' || echo "(none)"

## Clean old log directories in outs/logs/, keeping last N (default 2)
## Usage: make clean-logs [N=3]
.PHONY: clean-logs
clean-logs:
	@N=$${N:-2}; \
	LOGS_DIR="outs/logs"; \
	if [ ! -d "$$LOGS_DIR" ]; then \
		echo ">>> No logs directory at $$LOGS_DIR"; \
		exit 0; \
	fi; \
	dirs=$$(find $$LOGS_DIR -maxdepth 1 -mindepth 1 -type d | sort); \
	total=$$(echo "$$dirs" | grep -c "^" 2>/dev/null || echo 0); \
	if [ $$total -eq 0 ]; then \
		echo ">>> No log directories found"; \
		exit 0; \
	fi; \
	to_delete=$$((total - N)); \
	if [ $$to_delete -le 0 ]; then \
		echo ">>> $$total log directories (keeping all)"; \
	else \
		echo ">>> $$total log directories → deleting $$to_delete, keeping $$N"; \
		echo "$$dirs" | head -n $$to_delete | while read dir; do \
			echo "    - Removing: $$(basename $$dir)"; \
			rm -rf "$$dir"; \
		done; \
	fi; \
	echo ">>> Log cleanup complete"

## Undo last N commits (default 1), keeping changes staged
## Usage: make git-undo [N=3]
.PHONY: git-undo
git-undo:
	@n=$${N:-1}; \
	echo "Undoing last $$n commit(s). Messages (newest first):"; \
	echo "============================================================"; \
	for i in $$(seq 0 $$((n-1))); do \
		echo ""; \
		hash=$$(git log --format="%h" -n 1 HEAD~$$i); \
		msg=$$(git log --format="%B" -n 1 HEAD~$$i); \
		printf "%s \033[33m%s\033[0m\n\n" "$$hash" "$$msg"; \
		echo "------------------------------------------------------------"; \
	done; \
	echo "============================================================"; \
	git reset --soft HEAD~$$n && \
	echo ">>> Undid last $$n commit(s), changes remain staged" && \
	echo ">>> To recover: git reflog (commits are at HEAD@{1}, HEAD@{2}, etc.)"

#################################################################################
# Self Documenting Boilerplate                                                  #
#################################################################################

.DEFAULT_GOAL := help

define PRINT_HELP_PYSCRIPT
import re, sys; \
lines = '\n'.join([line for line in sys.stdin]); \
matches = re.findall(r'\n## (.*)\n[\s\S]+?\n([a-zA-Z_-]+):', lines); \
print('GameStudio - Interactive Experience Prototyping\n'); \
print('Available commands:\n'); \
print('\n'.join(['{:20}{}'.format(*reversed(match)) for match in matches]))
endef
export PRINT_HELP_PYSCRIPT

help:
	@$(PYTHON_INTERPRETER) -c "$${PRINT_HELP_PYSCRIPT}" < $(MAKEFILE_LIST)
