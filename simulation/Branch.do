# ==============================================================================
# File: simulation/Branch.do
# Usage:
#   do simulation/Branch.do true    ;# Dynamic Branch Prediction ON
#   do simulation/Branch.do false   ;# Static Predict-Not-Taken (BP OFF)
# ==============================================================================
if {$argc >= 1} {
    set dyn_bp $1
} else {
    set dyn_bp "true"
}

do simulation/compile.do
vcom -2008 -explicit -work work simulation/tb.vhd
vsim -voptargs=+acc -GMEM_FILE=simulation/Branch.mem -GIN_PORT_VAL=32'h00000030 -GENABLE_DYNAMIC_BP=$dyn_bp work.tb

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

echo "=== Running Branch.mem | ENABLE_DYNAMIC_BP=$dyn_bp ==="
run 80ns
force -freeze /tb/in_port 32'h00000050 0
run 10ns
force -freeze /tb/in_port 32'h00000100 0
run 10ns
force -freeze /tb/in_port 32'h00000300 0
run 10ns
force -freeze /tb/in_port 32'h0000FFFF 0
run 20ns
force -freeze /tb/in_port 32'h00000400 0
run -all

if {![batch_mode]} {
    wave zoom full
}
