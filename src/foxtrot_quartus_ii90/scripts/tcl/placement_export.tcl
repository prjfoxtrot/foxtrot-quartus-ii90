#!/usr/bin/env quartus_sh
# ----------------------------------------------------------------------
# placement_export.tcl
# ----------------------------------------------------------------------
# Description : Export a CSV of post-Fitter nodes (BEL, LOC, NET, VALUE)
#               for Foxtrot analysis.
#
# Usage:
#   quartus_sh -t placement_export.tcl \
#       project_name=<name> output_file=<csv>
#
# Required arguments
#   project_name – Quartus project/revision name.
#   output_file  – Destination CSV path.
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
foreach var {project_name output_file} {
    if {![info exists ::$var] || [set ::$var] eq ""} {
        abort "$var is required."
    }
}

# -------------------- main flow ---------------------------------------
if {[catch {project_open $project_name -revision $project_name} err]} {
    abort "project_open failed: $err" 2
}
if {[catch {load_package report} err]} {
    abort "load_package report failed: $err" 2
}

set nodes [get_names -filter * -observable_type post_fitter]

set fh [open $output_file w]
puts $fh "BEL,LOC,NET,VALUE"

foreach_in_collection node $nodes {
    set bel [get_name_info -info node_type $node]
    set net [get_name_info -info full_path $node]
    puts $fh "$bel,-,$net,-"
}

close $fh
project_close
exit 0
