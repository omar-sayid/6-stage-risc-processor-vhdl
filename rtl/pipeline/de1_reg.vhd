library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity de1_reg is
    port (
        clk               : in  std_logic;
        reset             : in  std_logic;
        flush             : in  std_logic;
        en                : in  std_logic;
        valid_in          : in  std_logic;
        data1_in          : in  std_logic_vector(31 downto 0);
        data2_in          : in  std_logic_vector(31 downto 0);
        addr_a_in         : in  std_logic_vector(2 downto 0);
        rdst_in           : in  std_logic_vector(2 downto 0);
        rsrc2_in          : in  std_logic_vector(2 downto 0);
        int_index_in      : in  std_logic;
        use_src_a_in      : in  std_logic;
        use_src_b_in      : in  std_logic;
        op_b_sel_in       : in  std_logic_vector(2 downto 0);
        sign_ext_in       : in  std_logic;
        alu_op_in         : in  std_logic_vector(3 downto 0);
        flag_write_in     : in  std_logic_vector(2 downto 0);
        concat_sel_in     : in  std_logic;
        addr_base_sel_in  : in  std_logic;
        sp_write_in       : in  std_logic;
        sp_op_in          : in  std_logic;
        branch_type_in    : in  std_logic_vector(2 downto 0);
        mem_addr_sel_in   : in  std_logic;
        mem_read_in       : in  std_logic;
        mem_write_in      : in  std_logic;
        reg_write_in      : in  std_logic;
        wb_sel_in         : in  std_logic_vector(1 downto 0);
        out_enable_in     : in  std_logic;
        is_hlt_in         : in  std_logic;
        is_swap_in        : in  std_logic;
        pc_from_mem_in    : in  std_logic;
        is_rti_in         : in  std_logic;
        pred_taken_in     : in  std_logic := '0';
        pred_target_in    : in  std_logic_vector(11 downto 0) := (others => '0');
        pc12_in           : in  std_logic_vector(11 downto 0) := (others => '0');
        valid_out         : out std_logic;
        data1_out         : out std_logic_vector(31 downto 0);
        data2_out         : out std_logic_vector(31 downto 0);
        addr_a_out        : out std_logic_vector(2 downto 0);
        rdst_out          : out std_logic_vector(2 downto 0);
        rsrc2_out         : out std_logic_vector(2 downto 0);
        int_index_out     : out std_logic;
        use_src_a_out     : out std_logic;
        use_src_b_out     : out std_logic;
        op_b_sel_out      : out std_logic_vector(2 downto 0);
        sign_ext_out      : out std_logic;
        alu_op_out        : out std_logic_vector(3 downto 0);
        flag_write_out    : out std_logic_vector(2 downto 0);
        concat_sel_out    : out std_logic;
        addr_base_sel_out : out std_logic;
        sp_write_out      : out std_logic;
        sp_op_out         : out std_logic;
        branch_type_out   : out std_logic_vector(2 downto 0);
        mem_addr_sel_out  : out std_logic;
        mem_read_out      : out std_logic;
        mem_write_out     : out std_logic;
        reg_write_out     : out std_logic;
        wb_sel_out        : out std_logic_vector(1 downto 0);
        out_enable_out    : out std_logic;
        is_hlt_out        : out std_logic;
        is_swap_out       : out std_logic;
        pc_from_mem_out   : out std_logic;
        is_rti_out        : out std_logic;
        pred_taken_out    : out std_logic;
        pred_target_out   : out std_logic_vector(11 downto 0);
        pc12_out          : out std_logic_vector(11 downto 0)
    );
end entity de1_reg;

architecture rtl of de1_reg is
begin

    process(clk, reset)
    begin
        if reset = '1' then
            valid_out <= '0';
        elsif rising_edge(clk) then
            if flush = '1' then
                valid_out <= '0';
            elsif en = '1' then
                valid_out <= valid_in;
            end if;
        end if;
    end process;

    process(clk)
    begin
        if rising_edge(clk) then
            if en = '1' then
                data1_out         <= data1_in;
                data2_out         <= data2_in;
                addr_a_out        <= addr_a_in;
                rdst_out          <= rdst_in;
                rsrc2_out         <= rsrc2_in;
                int_index_out     <= int_index_in;
                use_src_a_out     <= use_src_a_in;
                use_src_b_out     <= use_src_b_in;
                op_b_sel_out      <= op_b_sel_in;
                sign_ext_out      <= sign_ext_in;
                alu_op_out        <= alu_op_in;
                flag_write_out    <= flag_write_in;
                concat_sel_out    <= concat_sel_in;
                addr_base_sel_out <= addr_base_sel_in;
                sp_write_out      <= sp_write_in;
                sp_op_out         <= sp_op_in;
                branch_type_out   <= branch_type_in;
                mem_addr_sel_out  <= mem_addr_sel_in;
                mem_read_out      <= mem_read_in;
                mem_write_out     <= mem_write_in;
                reg_write_out     <= reg_write_in;
                wb_sel_out        <= wb_sel_in;
                out_enable_out    <= out_enable_in;
                is_hlt_out        <= is_hlt_in;
                is_swap_out       <= is_swap_in;
                pc_from_mem_out   <= pc_from_mem_in;
                is_rti_out        <= is_rti_in;
                pred_taken_out    <= pred_taken_in;
                pred_target_out   <= pred_target_in;
                pc12_out          <= pc12_in;
            end if;
        end if;
    end process;

end architecture rtl;
