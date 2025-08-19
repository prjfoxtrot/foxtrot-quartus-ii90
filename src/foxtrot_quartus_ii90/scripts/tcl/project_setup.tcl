#!/usr/bin/env quartus_sh
# ----------------------------------------------------------------------
# project_setup.tcl
# ----------------------------------------------------------------------
# Description : Non‑interactive creation and configuration of a Quartus II 9.0
#               project.  Meant to be invoked once per design before running
#               the compile flow with run_flow.tcl.
#
# Usage:
#   quartus_sh -t project_setup.tcl \
#       project_name=<name> part=<part> top_entity=<entity> \
#       files="file1.v,file2.v"
#
# Required arguments
#   project_name – Name for the project and its default revision.
#   part         – Exact part part number, e.g. EPF10K20RC208-3.
#   top_entity   – Top‑level HDL entity/module.
#
# Optional arguments
#   files        – Comma‑separated list of HDL source files (Verilog/VHDL).
#
# Exit status
#   0 – success
#   1 – missing required argument
#   2 – Quartus command failed
# ----------------------------------------------------------------------

# Abort helper ---------------------------------------------------------
proc abort {msg {code 1}} {
    puts stderr "Error: $msg"
    exit $code
}

# ----------------------------- Argument parsing -----------------------
foreach arg $argv {
    if {[regexp {([^=]+)=(.*)} $arg -> name val]} {
        set ::$name [string trim $val]
    }
}

# ------------------------- Validate parameters ------------------------
foreach var {project_name part top_entity} {
    if {![info exists ::$var] || [string length [set ::$var]] == 0} {
        abort "$var is required."
    }
}

if {![info exists ::files]} {
    set files ""
}

# -------------------------- Project creation --------------------------
if {[catch {project_new $project_name -overwrite -revision $project_name} err]} {
    abort "project_new failed: $err" 2
}

# ------------------------- Global assignments -------------------------
set_global_assignment -name DEVICE           $part
set_global_assignment -name TOP_LEVEL_ENTITY $top_entity

# --------------------------- Add source files -------------------------
foreach f [split $files ","] {
    set f_trim [string trim $f]
    if {$f_trim ne ""} {
        # Infer language from extension (.v / .vhd)
        if {[string match *.vhd $f_trim] || [string match *.vhdl $f_trim]} {
            set_global_assignment -name VHDL_FILE $f_trim
        } else {
            set_global_assignment -name VERILOG_FILE $f_trim
        }
    }
}

project_close
exit 0
