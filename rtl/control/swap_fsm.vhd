library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity swap_fsm is
    port (
        clk            : in  std_logic;
        reset          : in  std_logic;
        valid_wb       : in  std_logic;
        is_swap_wb     : in  std_logic;
        wb_sel_in      : in  std_logic_vector(1 downto 0);
        wb_sel_eff     : out std_logic_vector(1 downto 0);
        write_addr_sel : out std_logic;
        hold_mwb       : out std_logic;
        swap_block_d   : out std_logic
    );
end entity swap_fsm;

architecture rtl of swap_fsm is
    signal phase_w2 : std_logic;
begin

    process(clk, reset)
    begin
        if reset = '1' then
            phase_w2 <= '0';
        elsif rising_edge(clk) then
            if (valid_wb = '1') and (is_swap_wb = '1') then
                if phase_w2 = '0' then
                    phase_w2 <= '1';
                else
                    phase_w2 <= '0';
                end if;
            else
                phase_w2 <= '0';
            end if;
        end if;
    end process;

    process(valid_wb, is_swap_wb, phase_w2, wb_sel_in)
    begin
        wb_sel_eff     <= wb_sel_in;
        write_addr_sel <= '0';
        hold_mwb       <= '0';
        swap_block_d   <= '0';

        if (valid_wb = '1') and (is_swap_wb = '1') then
            if phase_w2 = '0' then
                wb_sel_eff     <= WB_OP_B;
                write_addr_sel <= '0';
                hold_mwb       <= '1';
                swap_block_d   <= '1';
            else
                wb_sel_eff     <= WB_E1_R;
                write_addr_sel <= '1';
                hold_mwb       <= '0';
                swap_block_d   <= '0';
            end if;
        end if;
    end process;

end architecture rtl;
