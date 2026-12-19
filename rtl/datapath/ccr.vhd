library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ccr is
    port (
        clk            : in  std_logic;
        reset          : in  std_logic;
        rti_restore_en : in  std_logic;
        rti_flags_in   : in  std_logic_vector(3 downto 0);
        br_clear_en    : in  std_logic;
        br_clear_mask  : in  std_logic_vector(2 downto 0);
        e1_flag_we     : in  std_logic;
        e1_flag_mask   : in  std_logic_vector(2 downto 0);
        alu_c          : in  std_logic;
        alu_n          : in  std_logic;
        alu_z          : in  std_logic;
        ccr_out        : out std_logic_vector(3 downto 0)
    );
end entity ccr;

architecture rtl of ccr is
    signal ccr_reg : std_logic_vector(3 downto 0);
begin

    process(clk, reset)
    begin
        if reset = '1' then
            ccr_reg <= "0000";
        elsif rising_edge(clk) then
            if rti_restore_en = '1' then
                ccr_reg <= '0' & rti_flags_in(2 downto 0);
            elsif (br_clear_en = '1') or (e1_flag_we = '1') then
                if (e1_flag_we = '1') and (e1_flag_mask(2) = '1') then
                    ccr_reg(2) <= alu_c;
                elsif (br_clear_en = '1') and (br_clear_mask(2) = '1') then
                    ccr_reg(2) <= '0';
                end if;
                if (e1_flag_we = '1') and (e1_flag_mask(1) = '1') then
                    ccr_reg(1) <= alu_n;
                elsif (br_clear_en = '1') and (br_clear_mask(1) = '1') then
                    ccr_reg(1) <= '0';
                end if;
                if (e1_flag_we = '1') and (e1_flag_mask(0) = '1') then
                    ccr_reg(0) <= alu_z;
                elsif (br_clear_en = '1') and (br_clear_mask(0) = '1') then
                    ccr_reg(0) <= '0';
                end if;
                ccr_reg(3) <= '0';
            end if;
        end if;
    end process;

    ccr_out <= ccr_reg;

end architecture rtl;
