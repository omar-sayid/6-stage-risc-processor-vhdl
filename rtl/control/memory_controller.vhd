library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity memory_controller is
    port (
        clk                 : in  std_logic;
        reset               : in  std_logic;
        rst_addr_sel        : in  std_logic;
        rst_mem_read        : in  std_logic;
        rst_done            : in  std_logic;
        ext_block_new_fetch : in  std_logic;
        ext_ram_busy        : in  std_logic;
        ext_addr_sel        : in  std_logic_vector(1 downto 0);
        ext_mem_write       : in  std_logic;
        ext_mem_read        : in  std_logic;
        ext_wdata_sel       : in  std_logic;
        ext_pc_load         : in  std_logic;
        valid_d             : in  std_logic;
        has_imm_d           : in  std_logic;
        data_stall          : in  std_logic;
        serial_fetch_stop   : in  std_logic;
        e2_branch_taken     : in  std_logic;
        wb_pc_load          : in  std_logic;
        valid_m             : in  std_logic;
        mem_addr_sel_m      : in  std_logic;
        mem_read_eff_m      : in  std_logic;
        mem_write_eff_m     : in  std_logic;
        index_addr_sel_m    : in  std_logic;
        int_index_m         : in  std_logic;
        e2_addr_m           : in  std_logic_vector(11 downto 0);
        sp_eff_m            : in  std_logic_vector(11 downto 0);
        e1_r_m              : in  std_logic_vector(31 downto 0);
        pc_cur              : in  std_logic_vector(31 downto 0);
        sp_cur              : in  std_logic_vector(31 downto 0);
        ccr_cur             : in  std_logic_vector(3 downto 0);
        ram_addr            : out std_logic_vector(11 downto 0);
        ram_din             : out std_logic_vector(31 downto 0);
        ram_we              : out std_logic;
        ram_ce              : out std_logic;
        fetch_accepted      : out std_logic;
        fetch_is_opcode     : out std_logic;
        d_can_issue         : out std_logic;
        replay_en           : out std_logic;
        replay_pending_out  : out std_logic
    );
end entity memory_controller;

architecture rtl of memory_controller is
    signal replay_pending_r : std_logic;
    signal m_ram_req        : std_logic;
    signal m_base_addr      : std_logic_vector(11 downto 0);
    signal m_addr_final     : std_logic_vector(11 downto 0);
    signal ext_ram_req      : std_logic;
    signal fetch_free       : std_logic;
    signal fetch_imm_req    : std_logic;
    signal fetch_rep_req    : std_logic;
    signal fetch_new_req    : std_logic;
    signal ram_ce_s         : std_logic;
    signal fetch_acc_s      : std_logic;
    signal fetch_op_s       : std_logic;
    signal d_issue_s        : std_logic;
    signal replay_en_s      : std_logic;
    signal replay_consumed  : std_logic;
begin

    m_ram_req    <= valid_m and (mem_read_eff_m or mem_write_eff_m);
    m_base_addr  <= sp_eff_m when (mem_addr_sel_m = '1') else e2_addr_m;
    m_addr_final <= ("00000000001" & int_index_m) when (index_addr_sel_m = '1') else m_base_addr;
    ext_ram_req  <= ext_mem_write or ext_mem_read;

    fetch_free    <= (not reset) and rst_done and (not rst_mem_read) and (not ext_ram_req) and
                     (not ext_ram_busy) and (not ext_pc_load) and (not m_ram_req) and
                     (not e2_branch_taken) and (not wb_pc_load);
    fetch_imm_req <= valid_d and has_imm_d and (not data_stall);
    fetch_rep_req <= (not (valid_d and data_stall)) and (not fetch_imm_req) and replay_pending_r;
    fetch_new_req <= (not (valid_d and data_stall)) and (not fetch_imm_req) and
                     (not replay_pending_r) and (not serial_fetch_stop) and (not ext_block_new_fetch);

    fetch_acc_s     <= fetch_free and (fetch_imm_req or fetch_rep_req or fetch_new_req);
    fetch_op_s      <= fetch_free and (fetch_rep_req or fetch_new_req);
    replay_consumed <= fetch_free and fetch_rep_req;

    ram_we   <= '0' when (reset = '1') or (rst_mem_read = '1') else
                ext_mem_write when (ext_ram_req = '1') else
                (m_ram_req and mem_write_eff_m);

    ram_ce_s <= '0' when (reset = '1') else
                (rst_mem_read or ext_ram_req or m_ram_req or fetch_acc_s);

    ram_addr <= (others => '0') when (rst_addr_sel = '1') or (reset = '1') else
                sp_cur(11 downto 0) when (ext_ram_req = '1') and (ext_addr_sel = EXT_ADDR_SP) else
                x"001"              when (ext_ram_req = '1') and (ext_addr_sel = EXT_ADDR_ONE) else
                m_addr_final        when (ext_ram_req = '1') or (m_ram_req = '1') else
                pc_cur(11 downto 0);

    ram_din <= (pc_cur(27 downto 0) & ccr_cur) when (ext_wdata_sel = '1') else e1_r_m;

    d_issue_s   <= valid_d and rst_done and (not e2_branch_taken) and (not wb_pc_load) and
                   (not data_stall) and ((not has_imm_d) or fetch_acc_s);

    replay_en_s <= (not reset) and rst_done and valid_d and (not d_issue_s) and
                   ram_ce_s and (not e2_branch_taken) and (not wb_pc_load);

    process(clk, reset)
    begin
        if reset = '1' then
            replay_pending_r <= '0';
        elsif rising_edge(clk) then
            if (e2_branch_taken = '1') or (wb_pc_load = '1') then
                replay_pending_r <= '0';
            elsif replay_en_s = '1' then
                replay_pending_r <= '1';
            elsif replay_consumed = '1' then
                replay_pending_r <= '0';
            end if;
        end if;
    end process;

    ram_ce             <= ram_ce_s;
    fetch_accepted     <= fetch_acc_s;
    fetch_is_opcode    <= fetch_op_s;
    d_can_issue        <= d_issue_s;
    replay_en          <= replay_en_s;
    replay_pending_out <= replay_pending_r;

end architecture rtl;
