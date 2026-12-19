library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity forwarding_unit is
    port (
        addr_a_e1     : in  std_logic_vector(2 downto 0);
        addr_b_e1     : in  std_logic_vector(2 downto 0);
        use_src_a_e1  : in  std_logic;
        use_src_b_e1  : in  std_logic;
        valid_e2      : in  std_logic;
        reg_write_e2  : in  std_logic;
        mem_read_e2   : in  std_logic;
        is_swap_e2    : in  std_logic;
        rdst_e2       : in  std_logic_vector(2 downto 0);
        valid_m       : in  std_logic;
        reg_write_m   : in  std_logic;
        mem_read_m    : in  std_logic;
        is_swap_m     : in  std_logic;
        rdst_m        : in  std_logic_vector(2 downto 0);
        valid_wb      : in  std_logic;
        reg_write_wb  : in  std_logic;
        waddr_wb      : in  std_logic_vector(2 downto 0);
        fwd_a_sel     : out std_logic_vector(1 downto 0);
        fwd_b_sel     : out std_logic_vector(1 downto 0)
    );
end entity forwarding_unit;

architecture rtl of forwarding_unit is
begin

    process(addr_a_e1, use_src_a_e1,
            valid_e2, reg_write_e2, mem_read_e2, is_swap_e2, rdst_e2,
            valid_m, reg_write_m, mem_read_m, is_swap_m, rdst_m,
            valid_wb, reg_write_wb, waddr_wb)
    begin
        fwd_a_sel <= FWD_NONE;
        if use_src_a_e1 = '1' then
            if (valid_e2 = '1') and (reg_write_e2 = '1') and (rdst_e2 = addr_a_e1) then
                if (mem_read_e2 = '0') and (is_swap_e2 = '0') then
                    fwd_a_sel <= FWD_E1E2;
                else
                    fwd_a_sel <= FWD_NONE;
                end if;
            elsif (valid_m = '1') and (reg_write_m = '1') and (rdst_m = addr_a_e1) then
                if (mem_read_m = '0') and (is_swap_m = '0') then
                    fwd_a_sel <= FWD_E2M;
                else
                    fwd_a_sel <= FWD_NONE;
                end if;
            elsif (valid_wb = '1') and (reg_write_wb = '1') and (waddr_wb = addr_a_e1) then
                fwd_a_sel <= FWD_WB;
            end if;
        end if;
    end process;

    process(addr_b_e1, use_src_b_e1,
            valid_e2, reg_write_e2, mem_read_e2, is_swap_e2, rdst_e2,
            valid_m, reg_write_m, mem_read_m, is_swap_m, rdst_m,
            valid_wb, reg_write_wb, waddr_wb)
    begin
        fwd_b_sel <= FWD_NONE;
        if use_src_b_e1 = '1' then
            if (valid_e2 = '1') and (reg_write_e2 = '1') and (rdst_e2 = addr_b_e1) then
                if (mem_read_e2 = '0') and (is_swap_e2 = '0') then
                    fwd_b_sel <= FWD_E1E2;
                else
                    fwd_b_sel <= FWD_NONE;
                end if;
            elsif (valid_m = '1') and (reg_write_m = '1') and (rdst_m = addr_b_e1) then
                if (mem_read_m = '0') and (is_swap_m = '0') then
                    fwd_b_sel <= FWD_E2M;
                else
                    fwd_b_sel <= FWD_NONE;
                end if;
            elsif (valid_wb = '1') and (reg_write_wb = '1') and (waddr_wb = addr_b_e1) then
                fwd_b_sel <= FWD_WB;
            end if;
        end if;
    end process;

end architecture rtl;
