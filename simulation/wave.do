# ==============================================================================
# File: simulation/wave.do
# Usage:
#   do simulation/wave.do                          (default: simulation/demo_program.mem, IN=0)
#   do simulation/wave.do simulation/my_test.mem         (custom .mem, IN=0)
#   do simulation/wave.do simulation/my_test.mem 00000005 (custom .mem, IN=0x00000005)
#
# Compiles RTL + simulation/tb.vhd, starts simulation, and opens the clean Wave
# window WITHOUT running — ready for manual run / force commands!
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

do simulation/compile.do
vcom -2008 -explicit -work work simulation/tb.vhd
vsim -voptargs=+acc -GMEM_FILE=$mem_file -GIN_PORT_VAL=32'h$in_hex work.tb

if {![batch_mode]} {
    onerror {resume}
    quietly WaveActivateNextPane {} 0

    add wave -noupdate -divider {Clock & Control}
    add wave -noupdate -label CLK       /tb/clk
    add wave -noupdate -label Reset     /tb/reset
    add wave -noupdate -label Interrupt /tb/intr_in

    add wave -noupdate -divider {I/O Ports}
    add wave -noupdate -radix hexadecimal -label IN.PORT  /tb/in_port
    add wave -noupdate -radix hexadecimal -label OUT.PORT /tb/out_port

    add wave -noupdate -divider {Special Registers}
    add wave -noupdate -radix hexadecimal -label PC    /tb/w_pc
    add wave -noupdate -radix hexadecimal -label SP    /tb/w_sp
    add wave -noupdate -radix binary      -label Flags /tb/w_flags

    add wave -noupdate -divider {General Purpose Registers}
    add wave -noupdate -radix hexadecimal -label R0 /tb/w_r0
    add wave -noupdate -radix hexadecimal -label R1 /tb/w_r1
    add wave -noupdate -radix hexadecimal -label R2 /tb/w_r2
    add wave -noupdate -radix hexadecimal -label R3 /tb/w_r3
    add wave -noupdate -radix hexadecimal -label R4 /tb/w_r4
    add wave -noupdate -radix hexadecimal -label R5 /tb/w_r5
    add wave -noupdate -radix hexadecimal -label R6 /tb/w_r6
    add wave -noupdate -radix hexadecimal -label R7 /tb/w_r7

    WaveRestoreCursors {{Cursor 1} {0 ns} 0}
    configure wave -namecolwidth 140
    configure wave -valuecolwidth 100
    configure wave -justifyvalue left
    configure wave -signalnamewidth 0
    configure wave -timelineunits ns
    update
}

# Handy helper for manual interrupt/reset pulses by cycle count (1 cycle = 10ns)
proc pulse_after {sig cycles {dur 2}} {
    run [expr {$cycles * 10}]ns
    force -freeze $sig 1
    run [expr {$dur * 10}]ns
    force -freeze $sig 0
    noforce $sig
}

echo "=== Ready (not run yet): MEM=$mem_file | IN.PORT=0x$in_hex ==="
echo "=== Use 'run -all', 'run 100ns', or 'pulse_after /tb/intr_in 20' ==="
