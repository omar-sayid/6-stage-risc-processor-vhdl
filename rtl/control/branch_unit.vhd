library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity branch_unit is
    port (
        valid_e2       : in  std_logic;
        branch_type_e2 : in  std_logic_vector(2 downto 0);
        ccr_in         : in  std_logic_vector(3 downto 0);
        branch_taken   : out std_logic;
        br_clear_en    : out std_logic;
        br_clear_mask  : out std_logic_vector(2 downto 0)
    );
end entity branch_unit;

architecture rtl of branch_unit is
begin

    process(valid_e2, branch_type_e2, ccr_in)
    begin
        branch_taken  <= '0';
        br_clear_en   <= '0';
        br_clear_mask <= "000";

        if valid_e2 = '1' then
            case branch_type_e2 is
                when BR_JZ =>
                    if ccr_in(0) = '1' then
                        branch_taken  <= '1';
                        br_clear_en   <= '1';
                        br_clear_mask <= "001";
                    end if;

                when BR_JN =>
                    if ccr_in(1) = '1' then
                        branch_taken  <= '1';
                        br_clear_en   <= '1';
                        br_clear_mask <= "010";
                    end if;

                when BR_JC =>
                    if ccr_in(2) = '1' then
                        branch_taken  <= '1';
                        br_clear_en   <= '1';
                        br_clear_mask <= "100";
                    end if;

                when BR_UNCOND =>
                    branch_taken  <= '1';
                    br_clear_en   <= '0';
                    br_clear_mask <= "000";

                when others =>
                    null;
            end case;
        end if;
    end process;

end architecture rtl;
