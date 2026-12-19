library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity writeback_unit is
    port (
        clk            : in  std_logic;
        reset          : in  std_logic;
        valid_wb       : in  std_logic;
        e1_r_wb        : in  std_logic_vector(31 downto 0);
        op_b_wb        : in  std_logic_vector(31 downto 0);
        ram_q_wb       : in  std_logic_vector(31 downto 0);
        rdst_wb        : in  std_logic_vector(2 downto 0);
        rsrc2_wb       : in  std_logic_vector(2 downto 0);
        wb_sel_eff     : in  std_logic_vector(1 downto 0);
        write_addr_sel : in  std_logic;
        reg_write_wb   : in  std_logic;
        out_enable_wb  : in  std_logic;
        pc_from_mem_wb : in  std_logic;
        is_rti_wb      : in  std_logic;
        rf_we_out      : out std_logic;
        rf_waddr_out   : out std_logic_vector(2 downto 0);
        rf_wdata_out   : out std_logic_vector(31 downto 0);
        wb_pc_load     : out std_logic; -- ret, rti, int index
        wb_pc_target   : out std_logic_vector(31 downto 0);
        rti_restore_en : out std_logic;
        rti_flags_out  : out std_logic_vector(3 downto 0);
        out_port_out   : out std_logic_vector(31 downto 0)
    );
end entity writeback_unit;

architecture rtl of writeback_unit is
    signal out_port_reg : std_logic_vector(31 downto 0);
begin

    process(wb_sel_eff, e1_r_wb, op_b_wb, ram_q_wb)
    begin
        case wb_sel_eff is
            when WB_E1_R => rf_wdata_out <= e1_r_wb;
            when WB_OP_B => rf_wdata_out <= op_b_wb;
            when WB_RAM  => rf_wdata_out <= ram_q_wb;
            when others  => rf_wdata_out <= e1_r_wb;
        end case;
    end process;

    rf_waddr_out <= rsrc2_wb when (write_addr_sel = '1') else rdst_wb;
    rf_we_out    <= valid_wb and reg_write_wb;

    wb_pc_load   <= valid_wb and pc_from_mem_wb;
    wb_pc_target <= (x"0" & ram_q_wb(31 downto 4)) when (is_rti_wb = '1') else ram_q_wb;

    rti_restore_en <= valid_wb and is_rti_wb;
    rti_flags_out  <= '0' & ram_q_wb(2 downto 0);

    process(clk, reset)
    begin
        if reset = '1' then
            out_port_reg <= (others => '0');
        elsif rising_edge(clk) then
            if (valid_wb = '1') and (out_enable_wb = '1') then
                out_port_reg <= e1_r_wb;
            end if;
        end if;
    end process;

    out_port_out <= out_port_reg;

end architecture rtl;
