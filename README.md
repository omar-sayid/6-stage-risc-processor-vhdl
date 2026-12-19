# 6-Stage Pipelined 32-Bit RISC Processor (VHDL)

A **32-bit Von Neumann (Unified Memory) 6-stage pipelined RISC CPU** implemented in VHDL-93/2008 with a custom two-pass Python assembler, ModelSim simulation testbench, and Intel Quartus Prime (Cyclone V) synthesis projects.

Developed for **CMPS 301 — Computer Architecture** by **Team 10**.

---

## Key Features

- **6-Stage Pipeline:**
  1. **Fetch (`F`):** Unified RAM instruction fetch + configurable branch prediction (`fd_reg`)
  2. **Decode (`D`):** Instruction decode, 2R1W register file read, and hazard detection (`de1_reg`)
  3. **Execute 1 (`E1`):** 32-bit ALU operations, E1E2/E2M/WB operand forwarding, CCR flag updates, and immediate word capture (`e1e2_reg`)
  4. **Execute 2 (`E2`):** Effective address calculation (`LDD`/`STD`), `SP` updates (`PUSH`/`POP`/`CALL`/`RET`/`INT`/`RTI`), and branch resolution / misprediction detection (`e2m_reg`)
  5. **Memory (`M`):** Single-port RAM read/write arbitration with fetch-conflict replay and two-cycle software interrupt handling (`mwb_reg`)
  6. **Writeback (`WB`):** Register writeback, two-cycle `SWAP` FSM, `OUT.PORT` register, `RET`/`RTI`/`INT` PC & flag restoration, and `HLT` clock gating

- **Unified Single-Port Memory (`4096 × 32-bit`):**
  - 12-bit word-addressable synchronous M10K RAM (`rtl/datapath/memory.vhd`)
  - Structural hazard resolution between instruction/immediate fetch and data memory access via the `memory_controller` replay mechanism
  - Memory-mapped vectors:
    - `0x000`: Reset vector (program entry point loaded by `reset_fsm`)
    - `0x001`: External hardware interrupt vector (`intr_in`)
    - `0x002`–`0x003`: Software interrupt vectors (`INT 0`, `INT 1`)

- **Hazard & Forwarding Support:**
  - Full forwarding from `E2`, `M`, and `WB` to `E1` (`forwarding_unit.vhd`)
  - Same-cycle **Write-First bypass** inside `register_file.vhd` (resolves `WB → D` hazards without stalling)
  - Load-use and `SWAP` stall detection (`hazard_detection_unit.vhd`)

- **Configurable Branch Prediction (`ENABLE_DYNAMIC_BP`):**
  - **Dynamic (`ENABLE_DYNAMIC_BP = true`):** 16-entry direct-mapped Branch Target Buffer (BTB) with 2-bit saturating counters (`branch_predictor.vhd`)
  - **Static (`ENABLE_DYNAMIC_BP = false`):** Predict-not-taken

- **Multi-Cycle FSMs & Hardware Controls:**
  - `reset_fsm.vhd`: Boots the CPU by reading the initial `PC` from `M[0]`
  - `swap_fsm.vhd`: Executes `SWAP Rdst, Rsrc2` across two WB cycles over a single-write-port register file
  - `software_int_fsm.vhd`: Handles `INT 0/1` (pushes `PC(27:0) & CCR`, fetches ISR vector)
  - `external_interrupt_fsm.vhd`: Drains the pipeline, saves `PC(27:0) & CCR` on stack, and jumps to `M[1]`
  - `clock_control.vhd`: Glitch-free falling-edge clock gating for `HLT` (uses Cyclone V `altclkctrl` for Quartus synthesis and behavioral gating for simulation)

---

## Instruction Set Architecture (ISA)

32-bit instructions (`[31:27]` opcode, `[26:24]` `Rdst`, `[23:21]` `Rsrc1`, `[20:18]` `Rsrc2`, `[0]` `INT` index) with an optional second 16-bit immediate/address word for 2-word instructions:

| Category | Instructions |
|---|---|
| **System / Control** | `NOP`, `HLT`, `SETC` |
| **One-Operand** | `NOT Rdst`, `INC Rdst`, `OUT Rsrc1`, `IN Rdst` |
| **Data Transfer** | `MOV Rdst, Rsrc1`, `SWAP Rdst, Rsrc2` |
| **Arithmetic & Logic** | `ADD`, `SUB`, `AND`, `IADD`, `CMP`, `SHR`, `SHL` |
| **Memory & Stack** | `LDM Rdst, imm`, `LDD Rdst, off(Rsrc1)`, `STD Rsrc1, off(Rsrc2)`, `PUSH Rsrc1`, `POP Rdst` |
| **Branches & Calls** | `JZ imm`, `JN imm`, `JC imm`, `JMP imm`, `CALL imm`, `RET` |
| **Interrupts** | `INT 0\|1`, `RTI` |

---

## Repository Structure

```text
.
├── rtl/
│   ├── cpu_pkg.vhd                     # Global constants, opcodes, mux/ALU encodings
│   ├── cpu_core.vhd                    # Top-level 6-stage CPU integration
│   ├── datapath/                       # alu, ccr, register_file, pc_unit, stack_pointer,
│   │                                   # execute1_datapath, execute2_datapath, memory, writeback_unit
│   ├── pipeline/                       # fd_reg, de1_reg, e1e2_reg, e2m_reg, mwb_reg
│   └── control/                        # control_unit, hazard_detection_unit, forwarding_unit,
│                                       # branch_unit, branch_predictor, memory_controller,
│                                       # reset_fsm, swap_fsm, software_int_fsm,
│                                       # external_interrupt_fsm, clock_control
├── assembler/
│   ├── assembler.py                    # Two-pass assembler (.asm -> .mem / .mif / .lst)
│   └── test_assembler.py               # Assembler unit tests
├── simulation/
│   ├── tb.vhd                          # VHDL-2008 testbench
│   ├── compile.do / wave.do / run.do   # ModelSim compile & run scripts
│   └── *.asm / *.mem / *.lst / *.do    # Test suites (OneOperand, TwoOperand, Memory,
│                                       # Branch, BranchPrediction, test3, test4)
├── quartus/                            # Quartus Prime project (Dynamic Branch Prediction)
├── quartus_static/                     # Quartus Prime project (Static Branch Prediction)
├── Design Changes Report.pdf           # Architecture & design changes documentation
├── Pipeline Hazards Report.pdf         # Pipeline hazards analysis report
├── Quartus Flow Summary Dynamic.png    # Quartus compilation summary (Dynamic BP)
├── Quartus Flow Summary Static.png     # Quartus compilation summary (Static BP)
└── Team_10.txt                         # Team roster
```

---

## Quick Start

### 1. Assemble a Program

From the repository root:

```bash
python assembler/assembler.py simulation/OneOperand.asm -o simulation/OneOperand.mem --hex --lst simulation/OneOperand.lst
```

Optional Quartus `.mif` generation:

```bash
python assembler/assembler.py program.asm -o simulation/program.mem --mif quartus/program.mif --hex
```

### 2. Run Simulation in ModelSim / Questa

Set ModelSim's current directory to the **repository root**, then run any test script in the Transcript:

```tcl
do simulation/OneOperand.do
do simulation/TwoOperand.do
do simulation/Memory.do
do simulation/Branch.do
do simulation/BranchPrediction.do
do simulation/test3.do
do simulation/test4.do
```

Pass `false` to test with static predict-not-taken instead of dynamic branch prediction:

```tcl
do simulation/BranchPrediction.do false
```

Or run any custom `.mem` file directly:

```tcl
do simulation/run.do simulation/my_test.mem 00000005
```

### 3. FPGA Synthesis (Intel Quartus Prime)

- Open `quartus/cpu_project.qpf` for the **Dynamic Branch Prediction** build (`ENABLE_DYNAMIC_BP = true`).
- Open `quartus_static/cpu_project.qpf` for the **Static Branch Prediction** build (`ENABLE_DYNAMIC_BP = false`).

---

## Team 10

- إبراهيم محمد رزق عبدالحافظ — `91250010`
- أبانوب أشرف عطا عازر — `91250005`
- عمر سيد محمد محمد — `91250459`
- بيشوي موريس تقاوي — `91250171`
