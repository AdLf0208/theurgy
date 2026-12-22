#!/usr/bin/env python3
"""Parse one `/theurgy info` line into shell assignments for `eval`.

The line is printed by `ports/theurgy/src/support.rs::readout`:

    Calcination Oven at [202, 102, 0]: lit=true, input minecraft:blackstone x2,
      output theurgy:alchemical_salt_strata x1, progress 0/100, heatCache 1, t=1234

    Pyromantic Brazier at [202, 101, 0]: lit=true, fuel empty, remaining 1598 ticks, t=1234

Every field is always printed, empty when the line does not carry it, so a
caller's earlier value can never leak into a later assertion. `ok=1` when the
line is one of ours.
"""
import re
import shlex
import sys

# Every field, and the pattern that finds it (a missing one stays empty).
PATTERNS = {
    "lit": r"lit=(\w+)",
    "open": r"open=(\w+)",
    "input": r"input ([a-z0-9_:]+) x(\d+)",
    "input2": r"input2 ([a-z0-9_:]+) x(\d+)",
    "input3": r"input3 ([a-z0-9_:]+) x(\d+)",
    "output": r"output ([a-z0-9_:]+) x(\d+)",
    "solvent": r"solvent ([a-z0-9_:]+) x(\d+)",
    "solute": r"solute ([a-z0-9_:]+) x(\d+)",
    "fluid": r"fluid ([a-z0-9_:]+) x(\d+)",
    "mercury": r"mercury ([a-z0-9_:]+) x(\d+)",
    "salt": r"salt ([a-z0-9_:]+) x(\d+)",
    "sulfur": r"sulfur ([a-z0-9_:]+) x(\d+)",
    "target": r"target (?:\[[^\]]*\] )?([a-z0-9_:]+) x(\d+)",
    "target_pos": r"target (\[[^\]]+\])",
    "result": r"result ([a-z0-9_:]+) x(\d+)",
    "sources": r"sources (\d+)",
    "wires": r"wires (\d+)",
    "inserters": r"inserters (\d+)",
    "extractors": r"extractors (\d+)",
    "filter": r"filter (none|attribute(?: (?:accept_or|accept_and|deny_list) \[(?:[^\[\]]|\[[^\]]*\])*\])?|list (?:allow|deny) \[[^\]]*\](?: respect)?), freq (-?\d+), enabled (\w+), dir (\w+), facing \w+, t=",
    "enabled": r"enabled[= ](\w+)",
    "facing": r"\(facing (\w+)\)|facing (\w+), t=",
    "caloric_target": r"target (\[[^\]]+\]|empty), enabled",
    "flux": r"flux (\d+)",
    "converting": r"converting (\d+)",
    "progress": r"progress (\d+)/(\d+)",
    "heat": r"heatCache (\d+)",
    "fuel": r"fuel ([a-z0-9_:]+) x(\d+)",
    "remaining": r"remaining (\d+) ticks",
    "t": r" t=(\d+)",
}
FIELDS = ["ok", "station", "lit", "open", "input", "input_count",
          "input2", "input2_count", "input3", "input3_count",
          "output", "output_count",
          "mercury", "mercury_count", "salt", "salt_count",
          "sulfur", "sulfur_count",
          "target", "target_count", "target_pos", "result", "result_count", "sources",
          "wires", "inserters", "extractors", "filter", "freq", "dir",
          "enabled", "caloric_target", "facing",
          "flux", "converting",
          "solvent", "solvent_mb",
          "solute", "solute_count", "fluid", "fluid_mb",
          "progress", "total", "heat", "fuel", "fuel_count", "remaining", "t"]


def main():
    line = sys.stdin.read().strip()
    out = dict.fromkeys(FIELDS, "")
    out["ok"] = "0"
    if line.startswith("Calcination Oven at "):
        out["station"] = "oven"
    elif line.startswith("Mercury Distiller at "):
        out["station"] = "distiller"
    elif line.startswith("Liquefaction Cauldron at "):
        out["station"] = "cauldron"
    elif line.startswith("Fermentation Vat at "):
        out["station"] = "vat"
    elif line.startswith("Digestion Vat at "):
        out["station"] = "digestion_vat"
    elif line.startswith("Incubator at "):
        out["station"] = "incubator"
    elif line.startswith("Incubator Mercury Vessel at "):
        out["station"] = "mercury_vessel"
    elif line.startswith("Incubator Salt Vessel at "):
        out["station"] = "salt_vessel"
    elif line.startswith("Incubator Sulfur Vessel at "):
        out["station"] = "sulfur_vessel"
    elif line.startswith("Pyromantic Brazier at "):
        out["station"] = "brazier"
    elif line.startswith("Sulfuric Flux Emitter at "):
        out["station"] = "emitter"
    elif line.startswith("Caloric Flux Emitter at "):
        out["station"] = "caloric_emitter"
    elif line.startswith("Mercury Catalyst at "):
        out["station"] = "catalyst"
    elif line.startswith("Reformation Source Pedestal at "):
        out["station"] = "source_pedestal"
    elif line.startswith("Reformation Target Pedestal at "):
        out["station"] = "target_pedestal"
    elif line.startswith("Reformation Result Pedestal at "):
        out["station"] = "result_pedestal"
    elif line.startswith("Sal Ammoniac Accumulator at "):
        out["station"] = "accumulator"
    elif line.startswith("Sal Ammoniac Tank at "):
        out["station"] = "sal_ammoniac_tank"
    elif line.startswith("Mercurial Connection Node at "):
        out["station"] = "connector_node"
    elif line.startswith("Mercurial Fluid Extractor at "):
        out["station"] = "fluid_extractor"
    elif line.startswith("Mercurial Fluid Inserter at "):
        out["station"] = "fluid_inserter"
    elif line.startswith("Mercurial Item Extractor at "):
        out["station"] = "item_extractor"
    elif line.startswith("Mercurial Item Inserter at "):
        out["station"] = "item_inserter"
    else:
        print("ok=0")
        return
    out["ok"] = "1"
    for name, pattern in PATTERNS.items():
        match = re.search(pattern, line)
        if not match:
            continue
        groups = match.groups()
        if name == "solvent":
            out["solvent"] = groups[0]
            out["solvent_mb"] = groups[1]
        elif name == "fluid":
            out["fluid"] = groups[0]
            out["fluid_mb"] = groups[1]
        elif name == "solute":
            out["solute"] = groups[0]
            out["solute_count"] = groups[1]
        elif name in ("input", "input2", "input3", "output", "fuel",
                      "mercury", "salt", "sulfur", "target", "result"):
            out[name] = groups[0]
            out[f"{name}_count"] = groups[1]
        elif name == "facing":
            out["facing"] = groups[0] or groups[1]
        elif name == "progress":
            out["progress"] = groups[0]
            out["total"] = groups[1]
        elif name == "filter":
            out["filter"] = groups[0]
            out["freq"] = groups[1]
            out["enabled"] = groups[2]
            out["dir"] = groups[3]
        else:
            out[name] = groups[0]
    for key in FIELDS:
        print(f"{key}={shlex.quote(out[key])}")


if __name__ == "__main__":
    main()
