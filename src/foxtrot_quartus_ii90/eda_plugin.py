"""
foxtrot_quartus_ii90.eda_plugin
================================

Quartus II 9.0 plug‑in implementing Foxtrot's *six‑verb* contract.
"""
from __future__ import annotations

import csv
import re
import shlex
from pathlib import Path
from typing import Any, Dict, Iterable, List

from foxtrot_core.bitgen.logging import get_logger
from foxtrot_core.bitgen.plugin.base import PluginBase
from foxtrot_core.bitgen.plugin.pins import PinResolverMixin
from foxtrot_core.bitgen.plugin.tcl import TclMixin

__all__ = ["QuartusPlugin"]

LOG = get_logger(__name__)


class QuartusPlugin(PinResolverMixin, TclMixin, PluginBase):
    """Altera Quartus II 9.0 backend."""

    # ------------------------------------------------------------------ #
    # helpers                                                            #
    # ------------------------------------------------------------------ #
    def _run(self, script: Path, log_name: str, *kv_pairs: str) -> None:
        """Invoke *script* via ``quartus_sh -t`` and capture its *log_name*."""
        cmd = [str(self.settings.tcl_executable), "-t", str(script), *kv_pairs]
        LOG.debug("quartus cmd: %s", " ".join(shlex.quote(c) for c in cmd))
        self.sh(cmd, log_name=log_name)

    # ------------------------------------------------------------------ #
    # phase 1 · initialisation                                           #
    # ------------------------------------------------------------------ #
    def create_project(
        self,
        *,
        part: str,
        top: str,
        hdl_files: Iterable[Path],
    ) -> None:
        self._run(
            self.tcl("project_setup"),
            "01_project_setup.log",
            f"project_name={self.fuzzer_name}",
            f"part={part}",
            f"top_entity={top}",
            "files=" + ",".join(f.name for f in hdl_files),
        )

    def add_constraints(
        self,
        *,
        pins: Dict[str, Any],
        locs: Dict[str, str],
    ) -> None:
        resolved = self.resolve_pins(pins)
        if resolved:
            self._run(
                self.tcl("constraints_pins"),
                "02_constraints_pins.log",
                f"project_name={self.fuzzer_name}",
                "pin_mappings="
                + ",".join(f"{p}={n}" for p, n in resolved.items()),
            )

        if locs:
            self._run(
                self.tcl("constraints_locs"),
                "03_constraints_locs.log",
                f"project_name={self.fuzzer_name}",
                "location_mappings=" + ",".join(f"{n}={l}" for n, l in locs.items()),
            )

    # ------------------------------------------------------------------ #
    # phase 2 · tool options                                             #
    # ------------------------------------------------------------------ #
    def configure_tool(self) -> None:  # noqa: D401 – imperative name fine
        self._run(
            self.tcl("tool_options"),
            "04_tool_options.log",
            f"project_name={self.fuzzer_name}",
        )

    # ------------------------------------------------------------------ #
    # phase 3 · build                                                    #
    # ------------------------------------------------------------------ #
    def build(self) -> None:  # noqa: D401
        self._run(
            self.tcl("run_flow"),
            "05_run_flow.log",
            f"project_name={self.fuzzer_name}",
        )

    # ------------------------------------------------------------------ #
    # phase 4 · artefacts                                                #
    # ------------------------------------------------------------------ #
    def bitstream(self) -> Path:
        try:
            return next(self.out_dir.glob("*.sof"))
        except StopIteration as exc:
            raise FileNotFoundError("Quartus produced no *.sof") from exc

    def netlist(self) -> Path:
        net = self.out_dir / "simulation" / "custom" / f"{self.fuzzer_name}.vo"
        if not net.is_file():
            raise FileNotFoundError(net)
        return net

    # ───────────────────────── phase 4 · artefacts helpers ────────────── #
    _RX_ATOM = re.compile(r"//\s*atom\s+is\s+at\s+(\S+)")
    _RX_CELL = re.compile(r"\bflex10ke_lcell\s+\\([^\s(]+)")
    _RX_MASK = re.compile(r'\.lut_mask\s*=\s*"([0-9A-Fa-f]+)"')

    def placement(self) -> Path:
        """Generate and enrich *placement.csv* (BEL, LOC, NET, VALUE)."""
        csv_path = self.out_dir / "placement.csv"

        # 1 · call Tcl exporter (creates placeholder CSV)
        self._run(
            self.tcl("placement_export"),
            "06_placement_export.log",
            f"project_name={self.fuzzer_name}",
            f"output_file={csv_path}",
        )
        if not csv_path.is_file():
            raise FileNotFoundError("placement.csv not produced")

        # 2 · build mapping {net → (bel, loc, mask)} from .vo netlist
        def _norm(name: str) -> str:
            name = name.lstrip("\\|")
            if name.startswith("LUTChain:"):
                name = name.removeprefix("LUTChain:")
            return name.replace("|LUT:", "|").split("~", 1)[0]

        mapping: dict[str, tuple[str, str, str]] = {}
        bel = loc = net = None

        for line in self.netlist().read_text().splitlines():
            if m := self._RX_ATOM.search(line):
                bel, loc = m.group(1).split("_", 1)
            elif m := self._RX_CELL.search(line):
                net = m.group(1)
            elif m := self._RX_MASK.search(line):
                mask = f"16'h{m.group(1).lower()}"
                if bel and loc and net:
                    mapping[_norm(net)] = (bel, loc, mask)
                bel = loc = net = None  # reset

        # 3 · patch CSV in‑place
        tmp_path = csv_path.with_suffix(".tmp")
        with csv_path.open(encoding="utf-8") as src, tmp_path.open(
            "w", newline="", encoding="utf-8"
        ) as dst:
            rdr = csv.DictReader(src)
            wrt = csv.DictWriter(dst, fieldnames=rdr.fieldnames)
            wrt.writeheader()

            for row in rdr:
                key = _norm(row["NET"])
                if key in mapping:
                    mbel, mloc, mmask = mapping[key]

                    if row["BEL"].lower() in {"comb", "-", ""}:
                        row["BEL"] = f"{mbel}_LUT" if mbel.startswith("LC") else mbel

                    if row["LOC"] in {"", "-"}:
                        row["LOC"] = mloc
                    if row["VALUE"] in {"", "-"}:
                        row["VALUE"] = mmask

                wrt.writerow(row)

        tmp_path.replace(csv_path)
        return csv_path

    # ------------------------------------------------------------------ #
    # optional helpers                                                   #
    # ------------------------------------------------------------------ #
    def bit_to_cfg(self, bit: Path) -> bytes:
        start, end = self.config.part.cfg_start_byte, self.config.part.cfg_end_byte
        raw = bit.read_bytes()[start : end + 1]

        def _invert(b: int) -> int:
            """Invert and nibble‑swap *b* (Quartus bitstream quirk)."""
            rev = lambda x: (
                ((x & 8) >> 3)
                | ((x & 4) >> 1)
                | ((x & 2) << 1)
                | ((x & 1) << 3)
            )
            hi, lo = (b & 0xF0) >> 4, b & 0x0F
            return (rev(lo) << 4) | rev(hi)

        return bytes(map(_invert, raw))

    @staticmethod
    def cfg_to_offsets(cfg: bytes) -> List[int]:
        """Return bit‑offsets set to '1' in *cfg*."""
        bitstr = "".join(f"{byte:08b}" for byte in cfg)
        return [i for i, bit in enumerate(bitstr) if bit == "1"]