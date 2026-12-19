library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity stack_pointer is
    port (
        clk        : in  std_logic;
        reset      : in  std_logic;
        sp_write   : in  std_logic;
        sp_op      : in  std_logic;
        ext_sp_dec : in  std_logic;
        sp_out     : out std_logic_vector(31 downto 0);
        sp_eff_out : out std_logic_vector(31 downto 0)
    );
end entity stack_pointer;

architecture rtl of stack_pointer is
    signal sp_reg   : std_logic_vector(31 downto 0);
    signal sp_delta : unsigned(31 downto 0);
    signal sp_next  : std_logic_vector(31 downto 0);
begin

    sp_delta <= to_unsigned(1, 32) when ((sp_op = '1') and (ext_sp_dec = '0')) else
                (others => '1');
    sp_next  <= std_logic_vector(unsigned(sp_reg) + sp_delta);

    sp_eff_out <= sp_next when (sp_op = '1') else sp_reg;
    sp_out     <= sp_reg;

    process(clk, reset)
    begin
        if reset = '1' then
            sp_reg <= SP_RESET_VAL;
        elsif rising_edge(clk) then
            if (ext_sp_dec = '1') or (sp_write = '1') then
                sp_reg <= sp_next;
            end if;
        end if;
    end process;

end architecture rtl;
