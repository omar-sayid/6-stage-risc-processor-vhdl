library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity execute2_datapath is
    port (
        e1_r_in       : in  std_logic_vector(31 downto 0);
        op_b_in       : in  std_logic_vector(31 downto 0);
        imm_e2_in     : in  std_logic_vector(31 downto 0);
        addr_base_sel : in  std_logic;
        e2_addr_out   : out std_logic_vector(11 downto 0)
    );
end entity execute2_datapath;

architecture rtl of execute2_datapath is
    signal base_val : std_logic_vector(11 downto 0);
begin

    base_val    <= op_b_in(11 downto 0) when (addr_base_sel = '1') else e1_r_in(11 downto 0);
    e2_addr_out <= std_logic_vector(unsigned(base_val) + unsigned(imm_e2_in(11 downto 0)));

end architecture rtl;
