library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity hazard_detection_unit is
    port (
        valid_d           : in  std_logic;
        addr_a_d          : in  std_logic_vector(2 downto 0);
        addr_b_d          : in  std_logic_vector(2 downto 0);
        use_src_a_d       : in  std_logic;
        use_src_b_d       : in  std_logic;
        is_hlt_d          : in  std_logic;
        pc_from_mem_d     : in  std_logic;
        valid_e1          : in  std_logic;
        mem_read_e1       : in  std_logic;
        reg_write_e1      : in  std_logic;
        rdst_e1           : in  std_logic_vector(2 downto 0);
        is_swap_e1        : in  std_logic;
        is_hlt_e1         : in  std_logic;
        pc_from_mem_e1    : in  std_logic;
        valid_e2          : in  std_logic;
        mem_read_e2       : in  std_logic;
        reg_write_e2      : in  std_logic;
        rdst_e2           : in  std_logic_vector(2 downto 0);
        is_swap_e2        : in  std_logic;
        is_hlt_e2         : in  std_logic;
        pc_from_mem_e2    : in  std_logic;
        valid_m           : in  std_logic;
        is_swap_m         : in  std_logic;
        is_hlt_m          : in  std_logic;
        pc_from_mem_m     : in  std_logic;
        valid_wb          : in  std_logic;
        swap_block_d      : in  std_logic;
        is_hlt_wb         : in  std_logic;
        pc_from_mem_wb    : in  std_logic;
        load_use_stall    : out std_logic;
        swap_stall        : out std_logic;
        data_stall        : out std_logic;
        serial_fetch_stop : out std_logic
    );
end entity hazard_detection_unit;

architecture rtl of hazard_detection_unit is
    signal e1_load_match : std_logic;
    signal e2_load_match : std_logic;
    signal lu_stall_s    : std_logic;
    signal sw_stall_s    : std_logic;
begin

    process(valid_d, addr_a_d, addr_b_d, use_src_a_d, use_src_b_d,
            valid_e1, mem_read_e1, reg_write_e1, rdst_e1)
    begin
        e1_load_match <= '0';
        if (valid_d = '1') and (valid_e1 = '1') and (mem_read_e1 = '1') and (reg_write_e1 = '1') then
            if ((use_src_a_d = '1') and (addr_a_d = rdst_e1)) or
               ((use_src_b_d = '1') and (addr_b_d = rdst_e1)) then
                e1_load_match <= '1';
            end if;
        end if;
    end process;

    process(valid_d, addr_a_d, addr_b_d, use_src_a_d, use_src_b_d,
            valid_e2, mem_read_e2, reg_write_e2, rdst_e2)
    begin
        e2_load_match <= '0';
        if (valid_d = '1') and (valid_e2 = '1') and (mem_read_e2 = '1') and (reg_write_e2 = '1') then
            if ((use_src_a_d = '1') and (addr_a_d = rdst_e2)) or
               ((use_src_b_d = '1') and (addr_b_d = rdst_e2)) then
                e2_load_match <= '1';
            end if;
        end if;
    end process;

    lu_stall_s <= e1_load_match or e2_load_match;

    sw_stall_s <= valid_d and (
                    (valid_e1 and is_swap_e1) or
                    (valid_e2 and is_swap_e2) or
                    (valid_m  and is_swap_m)  or
                    swap_block_d
                  );

    load_use_stall <= lu_stall_s;
    swap_stall     <= sw_stall_s;
    data_stall     <= lu_stall_s or sw_stall_s;

    serial_fetch_stop <= (valid_d  and (is_hlt_d  or pc_from_mem_d))  or
                         (valid_e1 and (is_hlt_e1 or pc_from_mem_e1)) or
                         (valid_e2 and (is_hlt_e2 or pc_from_mem_e2)) or
                         (valid_m  and (is_hlt_m  or pc_from_mem_m))  or
                         (valid_wb and (is_hlt_wb or pc_from_mem_wb));

end architecture rtl;
