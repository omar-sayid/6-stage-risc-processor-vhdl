library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity software_int_fsm is
    port (
        clk             : in  std_logic;
        reset           : in  std_logic;
        valid_m         : in  std_logic;
        concat_sel_m    : in  std_logic;
        mem_read_in     : in  std_logic;
        mem_write_in    : in  std_logic;
        mem_read_eff    : out std_logic;
        mem_write_eff   : out std_logic;
        index_addr_sel  : out std_logic;
        hold_e2m        : out std_logic;
        bubble_mwb      : out std_logic;
        sw_int_entering : out std_logic
    );
end entity software_int_fsm;

architecture rtl of software_int_fsm is
    signal phase_m2 : std_logic;
begin

    process(clk, reset)
    begin
        if reset = '1' then
            phase_m2 <= '0';
        elsif rising_edge(clk) then
            if (valid_m = '1') and (concat_sel_m = '1') then
                if phase_m2 = '0' then
                    phase_m2 <= '1';
                else
                    phase_m2 <= '0';
                end if;
            else
                phase_m2 <= '0';
            end if;
        end if;
    end process;

    process(valid_m, concat_sel_m, phase_m2, mem_read_in, mem_write_in)
    begin
        mem_read_eff    <= mem_read_in;
        mem_write_eff   <= mem_write_in;
        index_addr_sel  <= '0';
        hold_e2m        <= '0';
        bubble_mwb      <= '0';
        sw_int_entering <= '0';

        if (valid_m = '1') and (concat_sel_m = '1') then
            if phase_m2 = '0' then
                mem_write_eff   <= '1';
                mem_read_eff    <= '0';
                index_addr_sel  <= '0';
                hold_e2m        <= '1';
                bubble_mwb      <= '1';
                sw_int_entering <= '0';
            else
                mem_write_eff   <= '0';
                mem_read_eff    <= '1';
                index_addr_sel  <= '1';
                hold_e2m        <= '0';
                bubble_mwb      <= '0';
                sw_int_entering <= '1';
            end if;
        end if;
    end process;

end architecture rtl;
