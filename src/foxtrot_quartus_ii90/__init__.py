"""
foxtrot_quartus_ii90.__init__
=============================

Quartus II 9.0 plug-in.

"""
from __future__ import annotations

from .eda_plugin import QuartusPlugin as EDAPlugin, QuartusPlugin

__all__: list[str] = ["QuartusPlugin"]
