# AGENTS.md

Canonical instructions for coding agents editing this repository.
Contributor workflow (setup, pull requests, commits, licensing) lives in
[CONTRIBUTING.md](CONTRIBUTING.md).

## General

- Write all code, comments, docstrings, and documentation in English.
- Prioritize readability and clarity; break complex functions into smaller,
  manageable functions.
- Explain non-obvious design decisions and algorithmic approaches in comments.
- Keep runtime dependencies minimal; MATI is a standalone library.
- Keep imports grouped at the top of the file.
- Follow Ruff formatting from `pyproject.toml`; verify with
  `make format-check` and format with `make format`.

## Make commands

Append `UPGRADE=false` to every `make` command in this file, for example
`make format-check UPGRADE=false`. Most targets sync the environment first and
would otherwise upgrade all dependencies and change `uv.lock`. Only omit it when
the user explicitly asks for a dependency upgrade.

## Python conventions

- Use descriptive names and type hints for functions.
- Prefer built-in types for annotations (`int | float`, `list[str]`,
  `dict[str, int]`, `tuple[int, ...]`). Use `typing` only when no suitable
  built-in exists (`Callable`, `TypedDict`, `Protocol`, `Any`, `Literal`).
- Use Google-style docstrings with `Args` and `Returns` sections. Do not
  document raised errors (no `Raises` section).
- Every `.py` file except `__init__.py` must start with the MATI license
  header defined in
  [CONTRIBUTING.md](CONTRIBUTING.md#python-license-header).
- Validate edge cases and raise meaningful, specific exceptions (for example
  `ValueError` or `TypeError`); avoid broad `except Exception:` or bare
  `except:`.
- For dictionaries, use `.get(key, default)` when a key may be absent, and
  direct `[]` access when the key is guaranteed or already validated.
- Prefer list comprehensions over building lists with `append` loops.
- Use sets for membership checks and uniqueness when order is not needed.

## Testing

### Running tests

- Create or sync the environment with `make setup-venv`
  (`uv sync --all-extras`).
- Choose the unit test scope by the size of the change:
  - Only a few files changed: run the affected test files directly with
    `pytest test/<path/to/test>.py [<more test files>]` in an activated virtual
    environment, or with `uv run pytest ...` otherwise. `make` is not required.
  - Many files or shared code changed: run all unit tests with
    `make test-requirements`.
- Run coverage with `make test-coverage` (`.coveragerc` enforces
  `fail_under = 98`, branch coverage for `mati`, HTML and terminal reports).
- Generate an annotated coverage report with
  `uv run pytest --cov --cov-report=annotate:cov_annotate`. In `cov_annotate/`,
  lines starting with `!` are not covered.

### Layout and naming

- All tests live under `test/`; test modules match `test_*.py` and mirror the
  repository layout (for example `mati/mati.py` is tested in
  `test/test_mati.py`, and scripts are tested in `test/scripts/`).
- Example MAT-files live in `examples/`.
- Every test file starts with the MATI license header.
- Name tests `test_<function>_<scenario>` and document each with a
  Google-style docstring; document fixture parameters under `Args`.
- Write plain test functions against real objects (avoid test classes and
  per-class fixtures). Use built-in fixtures such as `tmp_path`, and
  `pytest.mark.parametrize` for shared assertions.

### Writing tests

- Cover positive, negative, and edge cases (empty inputs, invalid types,
  boundary values) for critical functions.
- Follow Arrange-Act-Assert and keep each test focused on one behavior.
- Check expected exceptions with `pytest.raises` and warnings with
  `pytest.warns`.
- Assert exact values where practical; otherwise use `pytest.approx` or an
  explicit tolerance.
- Keep tests independent, deterministic, and offline; avoid network access,
  execution-order dependence, and absolute user paths.
- Write outputs to `tmp_path`; never write into the repository or user
  directories outside temporary fixtures.
- Mock only external boundaries with `unittest.mock`, never code under test.
- Aim for full line coverage of changed code. Use `pragma: no cover` only for
  genuinely unreachable code.

## Markdown conventions

- Write all Markdown, comments, and documentation in English.
- Use `##` for H2 and `###` for H3; keep headings hierarchical and consistent
  with the surrounding document, and avoid H4 or deeper headings.
- Use `-` for bullets and `1.` for numbered lists; indent nested lists by two
  spaces.
- Use fenced code blocks with a language identifier (for example `python`,
  `bash`).
- Use descriptive link text and image alt text; use Markdown tables with a
  header row and aligned columns.
- Soft-wrap prose around 80 characters where practical.
- Separate sections with blank lines and avoid excessive whitespace.
- For GitHub admonitions, use only `NOTE`, `TIP`, `IMPORTANT`, `WARNING`, or
  `CAUTION` in `> [!TYPE]` format.
- Use YAML front matter only when required by tooling; `.agents/skills/**`
  files require minimal front matter (`name`, `description`).
