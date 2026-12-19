# ==============================================================================
# File: simulation/run.do
# Usage:
#   do simulation/run.do                           (default: simulation/demo_program.mem, IN=0)
#   do simulation/run.do simulation/my_test.mem          (custom .mem, IN=0)
#   do simulation/run.do simulation/my_test.mem 00000005 (custom .mem, IN=0x00000005)
#
# Compiles RTL + simulation/tb.vhd, starts simulation with Wave, and runs to HLT!
# ==============================================================================
if {$argc >= 1} {
    set mem_file $1
} else {
    set mem_file "simulation/demo_program.mem"
}

if {$argc >= 2} {
    set in_hex $2
} else {
    set in_hex "00000000"
}

do simulation/wave.do $mem_file $in_hex
run -all
if {![batch_mode]} {
    wave zoom full
}
