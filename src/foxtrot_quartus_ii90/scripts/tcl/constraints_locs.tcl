#!/usr/bin/env quartus_sh
# ----------------------------------------------------------------------
# constraints_locs.tcl
# ----------------------------------------------------------------------
# Description : Apply node-to-location constraints to a Quartus II 9.0
#               project (.qpf).
#
# Usage:
#   quartus_sh -t constraints_locs.tcl \
#       project_name=<name> \
#       location_mappings="nodeA=LOC_X1Y2,nodeB=LOC_X3Y4"
#
# Required arguments
#   project_name – Quartus project name (without .qpf).
#
# Optional arguments
#   location_mappings – Comma-separated "node=location" pairs.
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
if {![info exists location_mappings]} {
    set location_mappings ""
}

# -------------------- main flow ---------------------------------------
if {[catch {project_open $project_name} err]} {
    abort "project_open failed: $err" 2
}

if {$location_mappings ne ""} {
    foreach pair [split $location_mappings ,] {
        if {[regexp {^(.+?)=(.+)$} $pair -> node loc]} {
            puts "Assigning $node → $loc"
            if {[catch {set_location_assignment -to $node $loc} err]} {
                puts stderr "Warning: failed to assign $node ($err)"
            }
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
