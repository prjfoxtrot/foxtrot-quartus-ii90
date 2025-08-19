<!-- badges — swap shields.io for GitHub built-ins once infrastructure is live -->

<p align="center">
  <img src="https://raw.githubusercontent.com/prjfoxtrot/prjfoxtrot/main/media/foxtrot.png"
       width="120"
       alt="Foxtrot logo">
</p>
<h1 align="center">Foxtrot Quartus‑II 9.0 Plugin</h1>

<div align="center">

**Altera / Intel Quartus II 9.0 Web Edition** Project Foxtrot Plugin

<!-- CI status 
<a href="https://github.com/prjfoxtrot/foxtrot-quartus-ii90/actions/workflows/ci.yml">
  <img src="https://github.com/prjfoxtrot/foxtrot-quartus-ii90/actions/workflows/ci.yml/badge.svg" alt="CI status">
</a>
-->

<!-- Release packaging (wheel upload) -->
<a href="https://github.com/prjfoxtrot/foxtrot-quartus-ii90/actions/workflows/release-python.yml">
  <img src="https://github.com/prjfoxtrot/foxtrot-quartus-ii90/actions/workflows/release-python.yml/badge.svg?" alt="Package & Release status">
</a>

<!-- Code scanning 
<a href="https://github.com/prjfoxtrot/foxtrot-quartus-ii90/actions/workflows/codeql-analysis.yml">
  <img src="https://github.com/prjfoxtrot/foxtrot-quartus-ii90/actions/workflows/codeql-analysis.yml/badge.svg" alt="CodeQL analysis">
</a>
-->

<!-- Latest tag -->
<a href="https://github.com/prjfoxtrot/foxtrot-quartus-ii90/releases">
  <img src="https://img.shields.io/github/v/release/prjfoxtrot/foxtrot-quartus-ii90?include_prereleases" alt="Latest release">
</a>

<!-- Licence -->
<a href="LICENSE">
  <img src="https://img.shields.io/badge/License-Apache%202.0-green.svg" alt="License: Apache-2.0">
</a>

</div>

---

## Table of Contents

1. [Requirements](#requirements)
2. [Directory map](#directory-map)
3. [Configuration files](#configuration-files)
4. [Quick start](#quick-start)
5. [TCL script sequence](#tcl-script-sequence)
6. [Helper script contract](#helper-script-contract)
7. [Contributing](#contributing)
8. [Tagging & releases](#tagging--releases)
9. [Versioning](#versioning)
10. [Roadmap](#roadmap)
11. [License](#license)

---

## Requirements

| Component        | Tested / Supported                       | Notes                                                                                            |
| ---------------- | ---------------------------------------- | ------------------------------------------------------------------------------------------------ |
| **OS**           | Linux — **Ubuntu 22.04 LTS (x86_64)**    | Development & testing target.                                                                    |
| **Quartus II**   | **9.0 Build 132 Web Edition** (Windows)  | Run under **WINE** on Linux; configure path in `edas/quartus/ii90/eda.toml`.                     |
| **Foxtrot-core** | ≥ 0.1.0                                  | Provides umbrella CLI (`python -m foxtrot_core bitgen …`).                                       |
| **Python**       | 3.9 – 3.12                               | Use a virtual environment.                                                                       |
| **WINE**         | 8.x                                      | Needed to launch `quartus_sh.exe` from Linux. Set `use_wine = true` in `eda.toml`.               |

---

## Directory map

```text
foxtrot-quartus-ii90/
├─ src/foxtrot_quartus_ii90/
│  ├─ __init__.py
│  ├─ eda_plugin.py
│  └─ scripts/tcl/
│     ├─ project_setup.tcl
│     ├─ constraints_pins.tcl
│     ├─ constraints_locs.tcl
│     ├─ tool_options.tcl
│     ├─ run_flow.tcl
│     └─ placement_export.tcl
├─ pyproject.toml
├─ CHANGELOG.md
├─ README.md
├─ LICENSE
└─ .gitignore
```

---

## Configuration files

Foxtrot uses **pointer-style** workspace config:

* `project_settings.toml` (workspace root) holds **pointers**: `active_eda`, `active_part`, `active_fuzzer`, `db_path`.
* EDA/tool settings live in **`edas/<tool>/<ver>/eda.toml`**.
* Part metadata lives in **`parts/<vendor>/<family>/<part>/part.toml`** (+ `pinout.json`; `fabric.json` reserved for future use).
* An optional **override** TOML may temporarily change keys under `[project]`.

### A) `project_settings.toml` (workspace root)

```toml
[project]
active_part   = "parts/altera/flex10K/EPF10K20RC208-3"
active_eda    = "edas/quartus/ii90"
active_fuzzer = "fuzzers/1-generic/1-lc/1-lut/generic-lc-lut-1-cell_mask/script/generic-lc-lut-1-cell_mask.py"
db_path       = "bitstreams.db"
```

### B) `edas/quartus/ii90/eda.toml`

```toml
[eda]
plugin          = "quartus_ii90"                                   # entry-point (foxtrot.plugins)
tcl_executable  = "/home/you/opt/altera/90/quartus/bin/quartus_sh.exe"
use_wine        = true                                              # Quartus II 9.0 is Windows-only
wine_executable = "/usr/bin/wine"
```

> The `.exe` lives on your Linux filesystem; BitGen will launch it via WINE.

### C) `parts/<vendor>/<family>/<part>/part.toml`

```toml
[part]
name            = "EPF10K20RC208-3"
vendor          = "altera"
pin_definitions = "pinout.json"
fabric_params   = "fabric.json"     # reserved; may be unused today
cfg_start_byte  = 0xA8
cfg_end_byte    = 0x6E3F
```

`pinout.json` carries a vendor-neutral grid of package pins:

```json
{ "name": "PIN_79", "behavior": "clk", "X": 27, "Y": 53 }
```

### D) Optional override

```toml
# override.toml
[project]
active_part = "parts/altera/flex10K/EPF10K20RC208-3"
active_eda  = "edas/quartus/ii90"
```

Run with:

```bash
python -m foxtrot_core bitgen run -w /path/to/workspace -o /tmp/override.toml
```

---

## Quick start

> **Heads‑up** The Foxtrot VS Code extension [`prjfoxtrot`](https://github.com/prjfoxtrot/prjfoxtrot) auto‑fetches the correct wheels in normal use. Follow the steps below **only** if you’re contributing to Foxtrot or need the plug‑in before public wheels are available.

### A · Install (from Git)

```bash
python -m venv .venv && source .venv/bin/activate
python -m pip install -U pip

# Core
pip install "foxtrot-core @ git+https://github.com/prjfoxtrot/foxtrot-core.git"

# Quartus II 9.0 plugin
pip install "foxtrot-quartus-ii90 @ git+https://github.com/prjfoxtrot/foxtrot-quartus-ii90.git"
```

**Verify discovery & workspace wiring**

```bash
# Should list "quartus_ii90"
python -m foxtrot_core bitgen plugins

# Validate paths/files (part/EDA/fuzzer/db)
python -m foxtrot_core bitgen doctor -w /path/to/workspace
```

### B · Build the wheel yourself

```bash
# 1 · Clone
mkdir -p ~/dev && cd ~/dev
git clone https://github.com/prjfoxtrot/prjfoxtrot.git
git clone https://github.com/prjfoxtrot/foxtrot-quartus-ii90.git
cd foxtrot-quartus-ii90

# 2 · Build
python -m venv .venv && source .venv/bin/activate
python -m pip install -U pip build wheel
python -m build --wheel    # dist/foxtrot_quartus_ii90-*.whl

# 3 · Bundle into the Foxtrot extension (dev-mode)
cp dist/foxtrot_quartus_ii90-*.whl ../prjfoxtrot/plugins-bundled/

# 4 · Launch extension (F5 → “Extension Development Host”)
code ../prjfoxtrot
```

---

## TCL script sequence

1. **`project_setup.tcl`** – project creation & RTL import
2. **`constraints_pins.tcl`** / **`constraints_locs.tcl`** – pin & location locks
3. **`tool_options.tcl`** – optimisation flags
4. **`run_flow.tcl`** – synthesise → fit → asm → tan → eda
5. **`placement_export.tcl`** – vendor‑agnostic placement CSV

Artefacts and logs appear under `output/<timestamp>/`.

---

## Helper script contract

| Phase           | TCL helper             | Plug‑in hook                                | Artefacts produced     |
| --------------- | ---------------------- | ------------------------------------------- | ---------------------- |
| Project setup   | `project_setup.tcl`    | `create_project()`                          | `.qpf`, `.qsf`         |
| Constraints     | `constraints_pins.tcl` | `add_constraints()`                         | updated `.qsf`         |
|                 | `constraints_locs.tcl` |                                             |                        |
| Tool options    | `tool_options.tcl`     | `configure_tool()`                          | updated `.qsf`         |
| Build           | `run_flow.tcl`         | `build()`                                   | `.sof`, timing reports |
| Artefact export | `placement_export.tcl` | `bitstream()` / `netlist()` / `placement()` | `.sof`, `.vo`, CSV     |

---

## Contributing

1. **Fork & clone**

   ```bash
   git clone https://github.com/<your‑user>/foxtrot-quartus-ii90.git
   cd foxtrot-quartus-ii90
   git switch -c feat/<topic>          # or fix/<issue‑id>, docs/<area>, …
   ```

2. **Set up the dev tool‑chain** *(one‑liner)*

   ```bash
   python -m venv .venv && source .venv/bin/activate && pip install -e .[dev] && pre-commit install
   ```

3. **Pre‑commit checklist**

   1. Format & lint `ruff check . --fix && black .`
   2. Tests `pytest`
   3. Build wheel `python -m build --wheel`
   4. **Bump version** in `pyproject.toml` if adding a feature or fix.
   5. **Commit** using *Conventional Commits* — `feat(tcl): optimise fitter flags`, `fix(build): honour $TMP when exporting placement (#23)`.
   6. **Push & open a PR** — GitHub Actions will run lint + wheel build once workflows are enabled.

4. **PR etiquette**

* Keep changes focused and under ≈ 400 LoC when practical.
* Draft PRs are welcome — they trigger CI and invite early feedback.
* Explain **why** the change is needed, not just what it does.

---

## Tagging & releases

| Artefact             | Tag format                   | Example                      |
| -------------------- | ---------------------------- | ---------------------------- |
| Python wheel / sdist | `foxtrot-quartus-ii90-vX.Y.Z` | `foxtrot-quartus-ii90-v0.2.0` |

1. Cut a release branch: `git switch -c release/foxtrot-quartus-ii90-v0.2.0`

2. Update version + `CHANGELOG.md`.

3. Merge → **annotated tag** and push **only** the tag:

   ```bash
   git tag -a foxtrot-quartus-ii90-v0.2.0 -m "foxtrot-quartus-ii90 0.2.0"
   git push origin foxtrot-quartus-ii90-v0.2.0
   ```

4. CI uploads the wheel to a published GitHub Release.

---

## Versioning

Follows [Semantic Versioning 2.0](https://semver.org/).

* While < 1.0, **minor** bumps (`0.X.Y`) *may* break APIs.
* From 1.0 onward, only **major** bumps may break APIs.

Upgrade hints live in each `CHANGELOG.md`.

---

## Roadmap

* **End‑to‑end tests** – integrate vendor tools in CI via containerised runners.

---

## License

Foxtrot‑Quartus‑II90 is licensed under the **Apache License 2.0** (SPDX: `Apache‑2.0`). See the repository‑root [`LICENSE`](LICENSE) file for details.
