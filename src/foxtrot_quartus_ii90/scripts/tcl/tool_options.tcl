#!/usr/bin/env quartus_sh
# ----------------------------------------------------------------------
# tool_options.tcl
# ----------------------------------------------------------------------
# Description : Configure optimisation and simulation options for a
#               Quartus II 9.0 project.
#
# Usage:
#   quartus_sh -t tool_options.tcl project_name=<name>
#
# Required arguments
#   project_name – Quartus project name (without .qpf).
#
# Exit status
#   0 – success
#   1 – missing required argument
#   2 – Quartus command failed
# ----------------------------------------------------------------------

proc abort {msg {code 1}} {
    puts stderr "Error: $msg"
    exit $code
}

# -------------------- argument parsing --------------------------------
foreach arg $argv {
    if {[regexp {([^=]+)=(.*)} $arg -> name val]} {
        set ::$name [string trim $val]
    }
}

# -------------------- validation --------------------------------------
if {![info exists project_name] || $project_name eq ""} {
    abort "project_name=<name> is required."
}

# -------------------- main flow ---------------------------------------
if {[catch {project_open $project_name} err]} {
    abort "project_open failed: $err" 2
}

# Speed-oriented physical synthesis
set_global_assignment -name PHYSICAL_SYNTHESIS_EFFORT        "FAST"
set_global_assignment -name ROUTER_TIMING_OPTIMIZATION_LEVEL "MINIMUM"

# Emit extra simulation artefacts for Foxtrot
set_global_assignment -name EDA_SIMULATION_TOOL              "Custom Verilog HDL"
set_global_assignment -name EDA_OUTPUT_DATA_FORMAT           "VERILOG HDL" -section_id "Custom Verilog HDL"
set_global_assignment -name EDA_TIME_SCALE                   "1 ps"         -section_id "Custom Verilog HDL"

project_close
exit 0
