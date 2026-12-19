library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity register_file is
    port (
        clk      : in  std_logic;
        reset    : in  std_logic;
        we       : in  std_logic;
        waddr    : in  std_logic_vector(2 downto 0);
        wdata    : in  std_logic_vector(31 downto 0);
        raddr1   : in  std_logic_vector(2 downto 0);
        raddr2   : in  std_logic_vector(2 downto 0);
        rdata1   : out std_logic_vector(31 downto 0);
        rdata2   : out std_logic_vector(31 downto 0);
        regs_out : out reg_file_array_t --defined in cpu_pkg
    );
end entity register_file;

architecture rtl of register_file is
    signal regs : reg_file_array_t;
begin

    process(clk, reset)
    begin
        if reset = '1' then
            for i in 0 to 7 loop
                regs(i) <= (others => '0');
            end loop;
        elsif rising_edge(clk) then
            if we = '1' then
                regs(to_integer(unsigned(waddr))) <= wdata;
            end if;
        end if;
    end process;

    process(regs, we, waddr, wdata, raddr1)
    begin
        if (we = '1') and (waddr = raddr1) then
            rdata1 <= wdata;
        else
            rdata1 <= regs(to_integer(unsigned(raddr1)));
        end if;
    end process;

    process(regs, we, waddr, wdata, raddr2)
    begin
        if (we = '1') and (waddr = raddr2) then
            rdata2 <= wdata;
        else
            rdata2 <= regs(to_integer(unsigned(raddr2)));
        end if;
    end process;

    regs_out <= regs;

end architecture rtl;
