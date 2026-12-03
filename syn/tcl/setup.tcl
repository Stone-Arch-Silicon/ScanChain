# env: N LIB_DB OUT RTL SDC
foreach v {N LIB_DB OUT RTL SDC} { if {![info exists ::env($v)]} { puts "ERROR: env $v not set"; exit 1 } }
set N $::env(N); set OUT $::env(OUT); set LIB_DB $::env(LIB_DB)
file mkdir $OUT
define_design_lib WORK -path $OUT/WORK
set_app_var search_path       ". [file dirname $LIB_DB] $search_path"
set_app_var target_library    [file tail $LIB_DB]
set_app_var link_library      "* [file tail $LIB_DB]"
proc load_design {} {
    global N OUT
    analyze -format sverilog $::env(RTL)
    elaborate scan_chain -parameters "N=$N"
    set d [get_object_name [current_design]]
    if {$d ne "scan_chain"} { rename_design $d scan_chain }
    current_design scan_chain
    link
    check_design > $OUT/check_design.rpt
    read_sdc $::env(SDC)
}
