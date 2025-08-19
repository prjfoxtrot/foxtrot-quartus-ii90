#!/usr/bin/env quartus_sh
# ----------------------------------------------------------------------
# constraints_pins.tcl
# ----------------------------------------------------------------------
# Description : Apply package-pin ↔ signal mappings to a Quartus II 9.0
#               project.
#
# Usage:
#   quartus_sh -t constraints_pins.tcl \
#       project_name=<name> \
#       pin_mappings="PIN_A=SIG_A,PIN_B=SIG_B"
#
# Required arguments
#   project_name – Quartus project name (without .qpf).
#
# Optional arguments
#   pin_mappings – Comma-separated list of <package_pin>=<signal>.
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
if {![info exists pin_mappings]} {
    set pin_mappings ""
}

# -------------------- main flow ---------------------------------------
if {[catch {project_open $project_name} err]} {
    abort "project_open failed: $err" 2
}

if {$pin_mappings ne ""} {
    foreach pair [split $pin_mappings ,] {
        if {[regexp {^(.+?)=(.+)$} $pair -> pin signal]} {
            puts "Assigning $signal ↔ $pin"
            set_location_assignment -to $signal $pin
        } else {
            puts stderr "Warning: malformed mapping '$pair' – skipped"
        }
    }
}

if {[catch {export_assignments} err]} {
    abort "export_assignments failed: $err" 2
}

project_close
exit 0
