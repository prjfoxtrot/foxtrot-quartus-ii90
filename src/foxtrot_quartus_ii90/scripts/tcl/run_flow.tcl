#!/usr/bin/env quartus_sh
# run_flow.tcl
# ----------------------------------------------------------------------
# Description : Non‑interactive Quartus II 9.0 compilation flow used by
#               the Foxtrot fuzzing framework.  Opens the given project,
#               (re)exports assignments, runs the full compile flow and
#               writes outputs (.sof, .vo, reports) into the current
#               working directory.
#
# Usage       : quartus_sh -t run_flow.tcl project_name=<MyProject> \
#                             [num_threads=<N>]
#
# Inputs
#   project_name   – Quartus project name (without .qpf extension).
#   num_threads    – Optional override for parallel fitter threads.
#
# Outputs
#   <project_name>.sof              – Bitstream
#   simulation/custom/<name>.vo     – Gate‑level netlist
#   placement.csv                   – Placement CSV (exported separately)
# ----------------------------------------------------------------------

# ----------------------------------------------------------------------
# helper ::run_or_exit
# ----------------------------------------------------------------------
proc run_or_exit {cmd} {
    if {[catch {eval $cmd} err]} {
        puts stderr "Error executing '$cmd': $err"
        exit 1
    }
}

# ----------------------------------------------------------------------
# 1 · parse command‑line arguments
# ----------------------------------------------------------------------
foreach arg $argv {
    if {[regexp {(.+)=(.*)} $arg -> name val]} {
        set ::$name $val
    }
}

# ----------------------------------------------------------------------
# 2 · required arguments
# ----------------------------------------------------------------------
if {![info exists project_name] || $project_name eq ""} {
    puts stderr "Error: project_name=<name> is required."
    exit 1
}

# ----------------------------------------------------------------------
# 3 · optional arguments
# ----------------------------------------------------------------------
# Default to number of physical CPU cores when not provided
if {![info exists num_threads] || $num_threads eq ""} {
    set num_threads [lindex [get_environment_info -num_physical_processors] 0]
}

# ----------------------------------------------------------------------
# 4 · run flow
# ----------------------------------------------------------------------
run_or_exit "project_open $project_name"
run_or_exit "export_assignments"
run_or_exit "load_package flow"

run_or_exit {execute_module -tool map}
run_or_exit [format {execute_module -tool fit -args "--parallel=%s"} $num_threads]
run_or_exit {execute_module -tool asm}
run_or_exit {execute_module -tool tan}
run_or_exit {execute_module -tool eda}

puts "Quartus compilation for '$project_name' finished successfully."
exit 0