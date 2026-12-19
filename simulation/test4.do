# ==============================================================================
# File: simulation/test4.do
# Usage:
#   do simulation/test4.do true    ;# Dynamic Branch Prediction ON
#   do simulation/test4.do false   ;# Static Predict-Not-Taken (BP OFF)
#   do simulation/test4.do         ;# Default: Dynamic ON (true)
# ==============================================================================
if {$argc >= 1} {
    set dyn_bp $1
} else {
    set dyn_bp "true"
}

do simulation/compile.do
vcom -2008 -explicit -work work simulation/tb.vhd
vsim -voptargs=+acc -GMEM_FILE=simulation/test4.mem -GIN_PORT_VAL=32'h00000000 -GENABLE_DYNAMIC_BP=$dyn_bp -GMAX_CYCLES=1000 work.tb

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

echo "=== Running test4.mem | ENABLE_DYNAMIC_BP=$dyn_bp ==="

# Run until case 7 prints 0x00000070 on OUT.PORT
set guard 0
while {![string match "*00000070" [examine -radix hex /tb/out_port]] && $guard < 500} {
    run 10ns
    incr guard
}

# Raise INTR.IN for 1 clock (10ns) at 20, 51, and 83 clocks after case 7 prints 0x70
run 200ns
force -freeze /tb/intr_in 1 0
run 10ns
force -freeze /tb/intr_in 0 0

run 300ns
force -freeze /tb/intr_in 1 0
run 10ns
force -freeze /tb/intr_in 0 0

run 310ns
force -freeze /tb/intr_in 1 0
run 10ns
force -freeze /tb/intr_in 0 0
noforce /tb/intr_in

run -all

if {![batch_mode]} {
    wave zoom full
}
