# makefile to manage project
# commands:
#   - make setup-venv
#   - make test-requirements
#   - make test-coverage
#   - make format
#   - make format-check
#   - make thirdpartycheck
#   - make release-licenses
#   - make clean

UPGRADE ?= true
LOCKED ?= false
REINSTALL_PACKAGE ?=
LICENSE_ENV := .venv-licenses

# Platform detection for virtual environment binary path
ifeq ($(OS),Windows_NT)
	PLATFORM := windows
	PATHSEP := ;
else
	PLATFORM := unix
	PATHSEP := :
endif

# Main setup-venv target - uses POSIX shell commands (works with Git Bash on Windows)
.PHONY: setup-venv
setup-venv:
	echo "Syncing project dependencies:"
	@if [ "$(LOCKED)" = "true" ] || [ "$(LOCKED)" = "TRUE" ] || [ "$(LOCKED)" = "1" ]; then \
		uv sync --all-extras --locked $(if $(REINSTALL_PACKAGE),--reinstall-package $(REINSTALL_PACKAGE),); \
	elif [ "$(UPGRADE)" = "true" ] || [ "$(UPGRADE)" = "TRUE" ] || [ "$(UPGRADE)" = "1" ]; then \
		uv sync --all-extras --upgrade $(if $(REINSTALL_PACKAGE),--reinstall-package $(REINSTALL_PACKAGE),); \
	else \
		uv sync --all-extras $(if $(REINSTALL_PACKAGE),--reinstall-package $(REINSTALL_PACKAGE),); \
	fi

.PHONY: test-requirements
test-requirements: setup-venv
	uv run pytest

.PHONY: test-coverage
test-coverage: setup-venv
	NUMBA_DISABLE_JIT=1 uv run pytest --cov --cov-report=html --cov-report=term-missing

.PHONY: format
format: setup-venv
	uv run ruff format .

.PHONY: format-check
format-check: setup-venv
	uv run ruff format --check .

.PHONY: thirdpartycheck
thirdpartycheck: UPGRADE=false
thirdpartycheck: LOCKED=true
thirdpartycheck: setup-venv
	@echo ""
	@echo "Checking licenses of runtime dependencies..."
	@UV_PROJECT_ENVIRONMENT=$(LICENSE_ENV) uv sync --locked --no-dev --quiet
	@uv run --locked --no-sync pip-licenses --python $(LICENSE_ENV)/bin/python --format=plain
	@echo "Third-party license check complete."

.PHONY: release-licenses
release-licenses: thirdpartycheck
	@mkdir -p dist
	@cd dist && uv run --project .. --locked --no-sync pip-licenses \
		--python ../$(LICENSE_ENV)/bin/python --ignore-packages mati \
		--with-license-files --with-notice-files --no-license-path \
		--format=plain-vertical \
		--output-file THIRD_PARTY_LICENSES.txt
	@echo "Created dist/THIRD_PARTY_LICENSES.txt."

.PHONY: clean
clean:
	echo "Cleaning project..."; \
	rm -rf logs build dist examples/output docs/sphinx/_build cov_annotate htmlcov; \
	rm -rf *.egg-info; \
	find . -type f \( -name "*.pyc" -o -name "*.spec" \) -delete; \
	find . -type d \( -name "__pycache__" -o -name "log" -o -name ".pytest_cache" -o -name ".ruff_cache" \) -prune -exec rm -rf {} +; \
	rm -f .coverage .coverage.*; \
	echo "Project cleaned successfully in mode light.";
