library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity tb is
    generic (
        MEM_FILE          : string  := "simulation/demo_program.mem";
        IN_PORT_VAL       : std_logic_vector(31 downto 0) := x"00000000";
        ENABLE_DYNAMIC_BP : boolean := true;
        MAX_CYCLES        : integer := 500
    );
end entity tb;

architecture sim of tb is
    signal clk      : std_logic := '0';
    signal reset    : std_logic := '1';
    signal intr_in  : std_logic := '0';
    signal in_port  : std_logic_vector(31 downto 0) := IN_PORT_VAL;
    signal out_port : std_logic_vector(31 downto 0);
    signal sim_done : boolean := false;

    signal w_r0, w_r1, w_r2, w_r3 : std_logic_vector(31 downto 0);
    signal w_r4, w_r5, w_r6, w_r7 : std_logic_vector(31 downto 0);
    signal w_pc                   : std_logic_vector(31 downto 0);
    signal w_sp                   : std_logic_vector(31 downto 0);
    signal w_flags                : std_logic_vector(3 downto 0);

    function to_hex32(v : std_logic_vector(31 downto 0)) return string is
        constant HEX : string(1 to 16) := "0123456789ABCDEF";
        variable res : string(1 to 8);
    begin
        for i in 0 to 7 loop
            res(i+1) := HEX(to_integer(unsigned(v(31 - i*4 downto 28 - i*4))) + 1);
        end loop;
        return res;
    end function;
begin
    clk <= not clk after 5 ns when not sim_done else '0';

    dut : entity work.cpu_core
        generic map (
            MEM_INIT_FILE     => MEM_FILE,
            MIF_INIT_FILE     => "program.mif",
            ENABLE_DYNAMIC_BP => ENABLE_DYNAMIC_BP
        )
        port map (
            clk      => clk,
            reset    => reset,
            intr_in  => intr_in,
            in_port  => in_port,
            out_port => out_port
        );

    monitor_blk : block
        alias dut_regs   is << signal .tb.dut.rf_regs  : reg_file_array_t >>;
        alias dut_pc     is << signal .tb.dut.pc_cur   : std_logic_vector(31 downto 0) >>;
        alias dut_sp     is << signal .tb.dut.sp_cur   : std_logic_vector(31 downto 0) >>;
        alias dut_ccr    is << signal .tb.dut.ccr_cur  : std_logic_vector(3 downto 0) >>;
        alias dut_halted is << signal .tb.dut.halted_s : std_logic >>;
    begin
        w_r0    <= dut_regs(0);
        w_r1    <= dut_regs(1);
        w_r2    <= dut_regs(2);
        w_r3    <= dut_regs(3);
        w_r4    <= dut_regs(4);
        w_r5    <= dut_regs(5);
        w_r6    <= dut_regs(6);
        w_r7    <= dut_regs(7);
        w_pc    <= dut_pc;
        w_sp    <= dut_sp;
        w_flags <= dut_ccr;

        run_proc : process
            variable cycles : integer := 0;
        begin
            reset   <= '1';
            intr_in <= '0';
            in_port <= IN_PORT_VAL;
            for i in 1 to 3 loop
                wait until rising_edge(clk);
            end loop;
            reset <= '0';

            while cycles < MAX_CYCLES loop
                wait until rising_edge(clk);
                cycles := cycles + 1;
                wait for 1 ns;
                if dut_halted = '1' then
                    exit;
                end if;
            end loop;

            report "=== SIMULATION COMPLETE (" & MEM_FILE & ") ===" severity note;
            report "  Cycles   = " & integer'image(cycles) &
                   " | Halted = " & std_logic'image(dut_halted) severity note;
            report "  PC       = 0x" & to_hex32(dut_pc) &
                   " | SP = 0x" & to_hex32(dut_sp) &
                   " | OUT.PORT = 0x" & to_hex32(out_port) severity note;
            report "  R0=0x" & to_hex32(dut_regs(0)) &
                   " R1=0x" & to_hex32(dut_regs(1)) &
                   " R2=0x" & to_hex32(dut_regs(2)) &
                   " R3=0x" & to_hex32(dut_regs(3)) severity note;
            report "  R4=0x" & to_hex32(dut_regs(4)) &
                   " R5=0x" & to_hex32(dut_regs(5)) &
                   " R6=0x" & to_hex32(dut_regs(6)) &
                   " R7=0x" & to_hex32(dut_regs(7)) severity note;

            sim_done <= true;
            wait;
        end process;
    end block monitor_blk;
end architecture sim;
