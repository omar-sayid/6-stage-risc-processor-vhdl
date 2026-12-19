# ==============================================================================
# File: simulation/compile.do
# Description: Compiles all 26 VHDL RTL modules (VHDL-93) into library 'work'.
#              Run from Final_Static_ARC/ root directory.
# ==============================================================================

if {[file exists work]} {
    vdel -lib work -all
}
vlib work
vmap work work

# 1. Shared Package
vcom -93 -explicit rtl/cpu_pkg.vhd

# 2. Datapath Modules (9 files)
vcom -93 -explicit rtl/datapath/pc_unit.vhd
vcom -93 -explicit rtl/datapath/register_file.vhd
vcom -93 -explicit rtl/datapath/alu.vhd
vcom -93 -explicit rtl/datapath/ccr.vhd
vcom -93 -explicit rtl/datapath/stack_pointer.vhd
vcom -93 -explicit rtl/datapath/execute1_datapath.vhd
vcom -93 -explicit rtl/datapath/execute2_datapath.vhd
vcom -93 -explicit rtl/datapath/memory.vhd
vcom -93 -explicit rtl/datapath/writeback_unit.vhd

# 3. Pipeline Registers (5 files)
vcom -93 -explicit rtl/pipeline/fd_reg.vhd
vcom -93 -explicit rtl/pipeline/de1_reg.vhd
vcom -93 -explicit rtl/pipeline/e1e2_reg.vhd
vcom -93 -explicit rtl/pipeline/e2m_reg.vhd
vcom -93 -explicit rtl/pipeline/mwb_reg.vhd

# 4. Control & FSM Modules (10 files)
vcom -93 -explicit rtl/control/control_unit.vhd
vcom -93 -explicit rtl/control/hazard_detection_unit.vhd
vcom -93 -explicit rtl/control/forwarding_unit.vhd
vcom -93 -explicit rtl/control/branch_unit.vhd
vcom -93 -explicit rtl/control/branch_predictor.vhd
vcom -93 -explicit rtl/control/memory_controller.vhd
vcom -93 -explicit rtl/control/swap_fsm.vhd
vcom -93 -explicit rtl/control/software_int_fsm.vhd
vcom -93 -explicit rtl/control/external_interrupt_fsm.vhd
vcom -93 -explicit rtl/control/reset_fsm.vhd
vcom -93 -explicit rtl/control/clock_control.vhd

# 5. Top-level Processor Integration
vcom -93 -explicit rtl/cpu_core.vhd

echo "=== All 26 RTL files compiled cleanly ==="
