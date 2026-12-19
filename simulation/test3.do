set dyn_bp [expr {$argc >= 1 ? $1 : "true"}]

do simulation/compile.do
vcom -2008 -explicit -work work simulation/tb.vhd
vsim -voptargs=+acc -GMEM_FILE=simulation/test3.mem -GIN_PORT_VAL=32'h00000000 -GENABLE_DYNAMIC_BP=$dyn_bp work.tb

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

run -all
wave zoom full
