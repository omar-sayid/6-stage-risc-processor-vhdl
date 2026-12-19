library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity cpu_core is
    generic (
        MEM_INIT_FILE     : string  := "";
        MIF_INIT_FILE     : string  := "program.mif";
        ENABLE_DYNAMIC_BP : boolean := true
    );
    port (
        clk      : in  std_logic;
        reset    : in  std_logic;
        intr_in  : in  std_logic;
        in_port  : in  std_logic_vector(31 downto 0);
        out_port : out std_logic_vector(31 downto 0)
    );
end entity cpu_core;

architecture rtl of cpu_core is

    signal cpu_clk    : std_logic;
    signal halted_s   : std_logic;

    signal pc_cur     : std_logic_vector(31 downto 0);
    signal sp_cur     : std_logic_vector(31 downto 0);
    signal ccr_cur    : std_logic_vector(3 downto 0);
    signal rf_regs    : reg_file_array_t;
    signal out_port_s : std_logic_vector(31 downto 0);

    signal ram_addr   : std_logic_vector(11 downto 0);
    signal ram_din    : std_logic_vector(31 downto 0);
    signal ram_we     : std_logic;
    signal ram_ce     : std_logic;
    signal ram_q      : std_logic_vector(31 downto 0);

    signal rst_addr_sel : std_logic;
    signal rst_mem_read : std_logic;
    signal rst_pc_load  : std_logic;
    signal rst_done     : std_logic;

    signal pipeline_empty      : std_logic;
    signal ext_block_new_fetch : std_logic;
    signal ext_ram_busy        : std_logic;
    signal ext_addr_sel        : std_logic_vector(1 downto 0);
    signal ext_mem_write       : std_logic;
    signal ext_mem_read        : std_logic;
    signal ext_wdata_sel       : std_logic;
    signal ext_sp_dec          : std_logic;
    signal ext_pc_load         : std_logic;
    signal interrupt_active    : std_logic;

    signal fetch_accepted  : std_logic;
    signal fetch_is_opcode : std_logic;
    signal d_can_issue     : std_logic;
    signal replay_en       : std_logic;
    signal replay_pending  : std_logic;

    signal fd_flush  : std_logic;
    signal fd_en     : std_logic;
    signal valid_d   : std_logic;
    signal pc_d      : std_logic_vector(31 downto 0);

    signal pred_taken_f       : std_logic;
    signal pred_target_f      : std_logic_vector(11 downto 0);
    signal bp_pred_en_f       : std_logic;
    signal pred_taken_d       : std_logic;
    signal pred_target_d      : std_logic_vector(11 downto 0);
    signal has_imm_eff_d      : std_logic;
    signal pred_taken_e1      : std_logic;
    signal pred_target_e1     : std_logic_vector(11 downto 0);
    signal pc12_e1            : std_logic_vector(11 downto 0);
    signal e1_ram_q_imm       : std_logic_vector(15 downto 0);
    signal pred_taken_e2      : std_logic;
    signal pc12_e2            : std_logic_vector(11 downto 0);
    signal e2_is_branch       : std_logic;
    signal bp_update_en       : std_logic;
    signal e2_mispredict      : std_logic;
    signal e2_fallthrough     : std_logic_vector(31 downto 0);
    signal e2_redirect_target : std_logic_vector(31 downto 0);

    signal opcode_d        : std_logic_vector(4 downto 0);
    signal rdst_d          : std_logic_vector(2 downto 0);
    signal rsrc1_d         : std_logic_vector(2 downto 0);
    signal rsrc2_d         : std_logic_vector(2 downto 0);
    signal int_index_d     : std_logic;
    signal read_addr1_d    : std_logic_vector(2 downto 0);
    signal rf_rdata1_d     : std_logic_vector(31 downto 0);
    signal rf_rdata2_d     : std_logic_vector(31 downto 0);
    signal op_a_d          : std_logic_vector(31 downto 0);

    signal cu_read_addr1_sel : std_logic;
    signal cu_operand_a_sel  : std_logic;
    signal cu_use_src_a      : std_logic;
    signal cu_use_src_b      : std_logic;
    signal cu_has_imm        : std_logic;
    signal cu_op_b_sel       : std_logic_vector(2 downto 0);
    signal cu_sign_ext       : std_logic;
    signal cu_alu_op         : std_logic_vector(3 downto 0);
    signal cu_flag_write     : std_logic_vector(2 downto 0);
    signal cu_concat_sel     : std_logic;
    signal cu_addr_base_sel  : std_logic;
    signal cu_sp_write       : std_logic;
    signal cu_sp_op          : std_logic;
    signal cu_branch_type    : std_logic_vector(2 downto 0);
    signal cu_mem_addr_sel   : std_logic;
    signal cu_mem_read       : std_logic;
    signal cu_mem_write      : std_logic;
    signal cu_reg_write      : std_logic;
    signal cu_wb_sel         : std_logic_vector(1 downto 0);
    signal cu_out_enable     : std_logic;
    signal cu_is_hlt         : std_logic;
    signal cu_is_swap        : std_logic;
    signal cu_pc_from_mem    : std_logic;
    signal cu_is_rti         : std_logic;

    signal load_use_stall    : std_logic;
    signal swap_stall        : std_logic;
    signal data_stall        : std_logic;
    signal serial_fetch_stop : std_logic;

    signal de1_flush         : std_logic;
    signal de1_en            : std_logic;
    signal valid_e1          : std_logic;
    signal data1_e1          : std_logic_vector(31 downto 0);
    signal data2_e1          : std_logic_vector(31 downto 0);
    signal addr_a_e1         : std_logic_vector(2 downto 0);
    signal rdst_e1           : std_logic_vector(2 downto 0);
    signal rsrc2_e1          : std_logic_vector(2 downto 0);
    signal int_index_e1      : std_logic;
    signal use_src_a_e1      : std_logic;
    signal use_src_b_e1      : std_logic;
    signal op_b_sel_e1       : std_logic_vector(2 downto 0);
    signal sign_ext_e1       : std_logic;
    signal alu_op_e1         : std_logic_vector(3 downto 0);
    signal flag_write_e1     : std_logic_vector(2 downto 0);
    signal concat_sel_e1     : std_logic;
    signal addr_base_sel_e1  : std_logic;
    signal sp_write_e1       : std_logic;
    signal sp_op_e1          : std_logic;
    signal branch_type_e1    : std_logic_vector(2 downto 0);
    signal mem_addr_sel_e1   : std_logic;
    signal mem_read_e1       : std_logic;
    signal mem_write_e1      : std_logic;
    signal reg_write_e1      : std_logic;
    signal wb_sel_e1         : std_logic_vector(1 downto 0);
    signal out_enable_e1     : std_logic;
    signal is_hlt_e1         : std_logic;
    signal is_swap_e1        : std_logic;
    signal pc_from_mem_e1    : std_logic;
    signal is_rti_e1         : std_logic;

    signal pipe_advance      : std_logic;

    signal fwd_a_sel         : std_logic_vector(1 downto 0);
    signal fwd_b_sel         : std_logic_vector(1 downto 0);
    signal e1_result         : std_logic_vector(31 downto 0);
    signal e1_op_b           : std_logic_vector(31 downto 0);
    signal e1_imm_ext        : std_logic_vector(31 downto 0);
    signal alu_c             : std_logic;
    signal alu_n             : std_logic;
    signal alu_z             : std_logic;
    signal e1_flag_we        : std_logic;

    signal e1e2_flush        : std_logic;
    signal e1e2_en           : std_logic;
    signal valid_e2          : std_logic;
    signal e1_r_e2           : std_logic_vector(31 downto 0);
    signal op_b_e2           : std_logic_vector(31 downto 0);
    signal imm_ext_e2        : std_logic_vector(31 downto 0);
    signal rdst_e2           : std_logic_vector(2 downto 0);
    signal rsrc2_e2          : std_logic_vector(2 downto 0);
    signal int_index_e2      : std_logic;
    signal concat_sel_e2     : std_logic;
    signal addr_base_sel_e2  : std_logic;
    signal sp_write_e2       : std_logic;
    signal sp_op_e2          : std_logic;
    signal branch_type_e2    : std_logic_vector(2 downto 0);
    signal mem_addr_sel_e2   : std_logic;
    signal mem_read_e2       : std_logic;
    signal mem_write_e2      : std_logic;
    signal reg_write_e2      : std_logic;
    signal wb_sel_e2         : std_logic_vector(1 downto 0);
    signal out_enable_e2     : std_logic;
    signal is_hlt_e2         : std_logic;
    signal is_swap_e2        : std_logic;
    signal pc_from_mem_e2    : std_logic;
    signal is_rti_e2         : std_logic;

    signal e2_addr_calc      : std_logic_vector(11 downto 0);
    signal sp_eff_e2         : std_logic_vector(31 downto 0);
    signal e2_sp_write_eff   : std_logic;
    signal e2_branch_taken   : std_logic;
    signal br_clear_en       : std_logic;
    signal br_clear_mask     : std_logic_vector(2 downto 0);

    signal e2m_en            : std_logic;
    signal valid_m           : std_logic;
    signal e1_r_m            : std_logic_vector(31 downto 0);
    signal op_b_m            : std_logic_vector(31 downto 0);
    signal e2_addr_m         : std_logic_vector(11 downto 0);
    signal sp_eff_m          : std_logic_vector(11 downto 0);
    signal rdst_m            : std_logic_vector(2 downto 0);
    signal rsrc2_m           : std_logic_vector(2 downto 0);
    signal int_index_m       : std_logic;
    signal concat_sel_m      : std_logic;
    signal mem_addr_sel_m    : std_logic;
    signal mem_read_m        : std_logic;
    signal mem_write_m       : std_logic;
    signal reg_write_m       : std_logic;
    signal wb_sel_m          : std_logic_vector(1 downto 0);
    signal out_enable_m      : std_logic;
    signal is_hlt_m          : std_logic;
    signal is_swap_m         : std_logic;
    signal pc_from_mem_m     : std_logic;
    signal is_rti_m          : std_logic;

    signal mem_read_eff_m    : std_logic;
    signal mem_write_eff_m   : std_logic;
    signal index_addr_sel_m  : std_logic;
    signal hold_e2m          : std_logic;
    signal bubble_mwb        : std_logic;
    signal sw_int_entering   : std_logic;

    signal mwb_en            : std_logic;
    signal valid_wb          : std_logic;
    signal e1_r_wb           : std_logic_vector(31 downto 0);
    signal op_b_wb           : std_logic_vector(31 downto 0);
    signal rdst_wb           : std_logic_vector(2 downto 0);
    signal rsrc2_wb          : std_logic_vector(2 downto 0);
    signal reg_write_wb      : std_logic;
    signal wb_sel_wb         : std_logic_vector(1 downto 0);
    signal out_enable_wb     : std_logic;
    signal is_hlt_wb         : std_logic;
    signal is_swap_wb        : std_logic;
    signal pc_from_mem_wb    : std_logic;
    signal is_rti_wb         : std_logic;

    signal wb_sel_eff        : std_logic_vector(1 downto 0);
    signal write_addr_sel_wb : std_logic;
    signal hold_mwb          : std_logic;
    signal swap_block_d      : std_logic;
    signal rf_we_wb          : std_logic;
    signal rf_waddr_wb       : std_logic_vector(2 downto 0);
    signal rf_wdata_wb       : std_logic_vector(31 downto 0);
    signal wb_pc_load        : std_logic;
    signal wb_pc_target      : std_logic_vector(31 downto 0);
    signal rti_restore_en    : std_logic;
    signal rti_flags_wb      : std_logic_vector(3 downto 0);
    signal hlt_wb_valid      : std_logic;

begin

    hlt_wb_valid <= valid_wb and is_hlt_wb;

    u_clock_ctrl : entity work.clock_control
        port map (
            clk_in       => clk,
            reset        => reset,
            hlt_wb_valid => hlt_wb_valid,
            cpu_clk      => cpu_clk,
            halted_out   => halted_s
        );

    u_reset_fsm : entity work.reset_fsm
        port map (
            clk          => cpu_clk,
            reset        => reset,
            rst_addr_sel => rst_addr_sel,
            rst_mem_read => rst_mem_read,
            rst_pc_load  => rst_pc_load,
            rst_done     => rst_done
        );

    pipeline_empty <= (not valid_d) and (not valid_e1) and (not valid_e2) and
                      (not valid_m) and (not valid_wb) and (not replay_pending);

    u_ext_int_fsm : entity work.external_interrupt_fsm
        port map (
            clk                 => cpu_clk,
            reset               => reset,
            intr_in             => intr_in,
            rst_done            => rst_done,
            pipeline_empty      => pipeline_empty,
            sw_int_entering     => sw_int_entering,
            rti_wb_valid        => rti_restore_en,
            ext_block_new_fetch => ext_block_new_fetch,
            ext_ram_busy        => ext_ram_busy,
            ext_addr_sel        => ext_addr_sel,
            ext_mem_write       => ext_mem_write,
            ext_mem_read        => ext_mem_read,
            ext_wdata_sel       => ext_wdata_sel,
            ext_sp_dec          => ext_sp_dec,
            ext_pc_load         => ext_pc_load,
            interrupt_active    => interrupt_active
        );

    gen_dyn_bp : if ENABLE_DYNAMIC_BP generate
        u_bp : entity work.branch_predictor
            port map (
                clk           => cpu_clk,
                reset         => reset,
                fetch_pc      => pc_cur(11 downto 0),
                pred_taken    => pred_taken_f,
                pred_target   => pred_target_f,
                update_en     => bp_update_en,
                update_pc     => pc12_e2,
                update_taken  => e2_branch_taken,
                update_target => imm_ext_e2(11 downto 0)
            );
        bp_pred_en_f       <= fetch_is_opcode and pred_taken_f;
        has_imm_eff_d      <= cu_has_imm and (not pred_taken_d);
        e1_ram_q_imm       <= ("0000" & pred_target_e1) when (pred_taken_e1 = '1') else ram_q(15 downto 0);
        e2_is_branch       <= '1' when (branch_type_e2 /= BR_NONE) else '0';
        bp_update_en       <= valid_e2 and pipe_advance and e2_is_branch;
        e2_mispredict      <= valid_e2 and (e2_branch_taken xor pred_taken_e2);
        e2_fallthrough     <= x"00000" & std_logic_vector(unsigned(pc12_e2) + 2);
        e2_redirect_target <= imm_ext_e2 when (e2_branch_taken = '1') else e2_fallthrough;
    end generate gen_dyn_bp;

    gen_static_bp : if not ENABLE_DYNAMIC_BP generate
        pred_taken_f       <= '0';
        pred_target_f      <= (others => '0');
        bp_pred_en_f       <= '0';
        has_imm_eff_d      <= cu_has_imm;
        e1_ram_q_imm       <= ram_q(15 downto 0);
        e2_is_branch       <= '0';
        bp_update_en       <= '0';
        e2_mispredict      <= e2_branch_taken;
        e2_fallthrough     <= (others => '0');
        e2_redirect_target <= imm_ext_e2;
    end generate gen_static_bp;

    u_pc : entity work.pc_unit
        port map (
            clk              => cpu_clk,
            reset            => reset,
            rst_pc_load      => rst_pc_load,
            ext_pc_load      => ext_pc_load,
            wb_pc_load       => wb_pc_load,
            e2_branch_taken  => e2_mispredict,
            replay_en        => replay_en,
            pc_inc_en        => fetch_accepted,
            bp_pred_taken    => bp_pred_en_f,
            bp_pred_target   => pred_target_f,
            ram_q            => ram_q,
            wb_pc_target     => wb_pc_target,
            e2_branch_target => e2_redirect_target,
            replay_pc        => pc_d,
            pc_out           => pc_cur
        );

    u_mem_ctrl : entity work.memory_controller
        port map (
            clk                 => cpu_clk,
            reset               => reset,
            rst_addr_sel        => rst_addr_sel,
            rst_mem_read        => rst_mem_read,
            rst_done            => rst_done,
            ext_block_new_fetch => ext_block_new_fetch,
            ext_ram_busy        => ext_ram_busy,
            ext_addr_sel        => ext_addr_sel,
            ext_mem_write       => ext_mem_write,
            ext_mem_read        => ext_mem_read,
            ext_wdata_sel       => ext_wdata_sel,
            ext_pc_load         => ext_pc_load,
            valid_d             => valid_d,
            has_imm_d           => has_imm_eff_d,
            data_stall          => data_stall,
            serial_fetch_stop   => serial_fetch_stop,
            e2_branch_taken     => e2_mispredict,
            wb_pc_load          => wb_pc_load,
            valid_m             => valid_m,
            mem_addr_sel_m      => mem_addr_sel_m,
            mem_read_eff_m      => mem_read_eff_m,
            mem_write_eff_m     => mem_write_eff_m,
            index_addr_sel_m    => index_addr_sel_m,
            int_index_m         => int_index_m,
            e2_addr_m           => e2_addr_m,
            sp_eff_m            => sp_eff_m,
            e1_r_m              => e1_r_m,
            pc_cur              => pc_cur,
            sp_cur              => sp_cur,
            ccr_cur             => ccr_cur,
            ram_addr            => ram_addr,
            ram_din             => ram_din,
            ram_we              => ram_we,
            ram_ce              => ram_ce,
            fetch_accepted      => fetch_accepted,
            fetch_is_opcode     => fetch_is_opcode,
            d_can_issue         => d_can_issue,
            replay_en           => replay_en,
            replay_pending_out  => replay_pending
        );

    u_ram : entity work.memory
        generic map (
            MEM_INIT_FILE => MEM_INIT_FILE,
            MIF_INIT_FILE => MIF_INIT_FILE
        )
        port map (
            clk  => cpu_clk,
            ce   => ram_ce,
            we   => ram_we,
            addr => ram_addr,
            din  => ram_din,
            q    => ram_q
        );

    process(rst_done, e2_mispredict, wb_pc_load, replay_en,
            fetch_is_opcode, valid_d, d_can_issue, ram_ce)
    begin
        if (rst_done = '0') or (e2_mispredict = '1') or
           (wb_pc_load = '1') or (replay_en = '1') then
            fd_flush <= '1';
            fd_en    <= '1';
        elsif fetch_is_opcode = '1' then
            fd_flush <= '0';
            fd_en    <= '1';
        elsif (valid_d = '1') and (d_can_issue = '0') and (ram_ce = '0') then
            fd_flush <= '0';
            fd_en    <= '0';
        else
            fd_flush <= '1';
            fd_en    <= '1';
        end if;
    end process;

    u_fd_reg : entity work.fd_reg
        port map (
            clk             => cpu_clk,
            reset           => reset,
            flush           => fd_flush,
            en              => fd_en,
            valid_in        => fetch_is_opcode,
            pc_in           => pc_cur,
            pred_taken_in   => bp_pred_en_f,
            pred_target_in  => pred_target_f,
            valid_out       => valid_d,
            pc_out          => pc_d,
            pred_taken_out  => pred_taken_d,
            pred_target_out => pred_target_d
        );

    opcode_d    <= ram_q(31 downto 27);
    rdst_d      <= ram_q(26 downto 24);
    rsrc1_d     <= ram_q(23 downto 21);
    rsrc2_d     <= ram_q(20 downto 18);
    int_index_d <= ram_q(0);

    u_control_unit : entity work.control_unit
        port map (
            opcode         => opcode_d,
            read_addr1_sel => cu_read_addr1_sel,
            operand_a_sel  => cu_operand_a_sel,
            use_source_a   => cu_use_src_a,
            use_source_b   => cu_use_src_b,
            has_imm        => cu_has_imm,
            operand_b_sel  => cu_op_b_sel,
            sign_ext       => cu_sign_ext,
            alu_op         => cu_alu_op,
            flag_write     => cu_flag_write,
            concat_sel     => cu_concat_sel,
            addr_base_sel  => cu_addr_base_sel,
            sp_write       => cu_sp_write,
            sp_op          => cu_sp_op,
            branch_type    => cu_branch_type,
            mem_addr_sel   => cu_mem_addr_sel,
            mem_read       => cu_mem_read,
            mem_write      => cu_mem_write,
            reg_write      => cu_reg_write,
            wb_sel         => cu_wb_sel,
            out_enable     => cu_out_enable,
            is_hlt         => cu_is_hlt,
            is_swap        => cu_is_swap,
            pc_from_mem    => cu_pc_from_mem,
            is_rti         => cu_is_rti
        );

    read_addr1_d <= rdst_d when (cu_read_addr1_sel = '1') else rsrc1_d;

    u_reg_file : entity work.register_file
        port map (
            clk      => cpu_clk,
            reset    => reset,
            we       => rf_we_wb,
            waddr    => rf_waddr_wb,
            wdata    => rf_wdata_wb,
            raddr1   => read_addr1_d,
            raddr2   => rsrc2_d,
            rdata1   => rf_rdata1_d,
            rdata2   => rf_rdata2_d,
            regs_out => rf_regs
        );

    op_a_d <= pc_d when (cu_operand_a_sel = '1') else rf_rdata1_d;

    u_hdu : entity work.hazard_detection_unit
        port map (
            valid_d           => valid_d,
            addr_a_d          => read_addr1_d,
            addr_b_d          => rsrc2_d,
            use_src_a_d       => cu_use_src_a,
            use_src_b_d       => cu_use_src_b,
            is_hlt_d          => cu_is_hlt,
            pc_from_mem_d     => cu_pc_from_mem,
            valid_e1          => valid_e1,
            mem_read_e1       => mem_read_e1,
            reg_write_e1      => reg_write_e1,
            rdst_e1           => rdst_e1,
            is_swap_e1        => is_swap_e1,
            is_hlt_e1         => is_hlt_e1,
            pc_from_mem_e1    => pc_from_mem_e1,
            valid_e2          => valid_e2,
            mem_read_e2       => mem_read_e2,
            reg_write_e2      => reg_write_e2,
            rdst_e2           => rdst_e2,
            is_swap_e2        => is_swap_e2,
            is_hlt_e2         => is_hlt_e2,
            pc_from_mem_e2    => pc_from_mem_e2,
            valid_m           => valid_m,
            is_swap_m         => is_swap_m,
            is_hlt_m          => is_hlt_m,
            pc_from_mem_m     => pc_from_mem_m,
            valid_wb          => valid_wb,
            swap_block_d      => swap_block_d,
            is_hlt_wb         => is_hlt_wb,
            pc_from_mem_wb    => pc_from_mem_wb,
            load_use_stall    => load_use_stall,
            swap_stall        => swap_stall,
            data_stall        => data_stall,
            serial_fetch_stop => serial_fetch_stop
        );

    pipe_advance <= (not hold_e2m) and (not hold_mwb);
    de1_en       <= pipe_advance;
    de1_flush    <= e2_mispredict or (not d_can_issue);

    u_de1_reg : entity work.de1_reg
        port map (
            clk               => cpu_clk,
            reset             => reset,
            flush             => de1_flush,
            en                => de1_en,
            valid_in          => d_can_issue,
            data1_in          => op_a_d,
            data2_in          => rf_rdata2_d,
            addr_a_in         => read_addr1_d,
            rdst_in           => rdst_d,
            rsrc2_in          => rsrc2_d,
            int_index_in      => int_index_d,
            use_src_a_in      => cu_use_src_a,
            use_src_b_in      => cu_use_src_b,
            op_b_sel_in       => cu_op_b_sel,
            sign_ext_in       => cu_sign_ext,
            alu_op_in         => cu_alu_op,
            flag_write_in     => cu_flag_write,
            concat_sel_in     => cu_concat_sel,
            addr_base_sel_in  => cu_addr_base_sel,
            sp_write_in       => cu_sp_write,
            sp_op_in          => cu_sp_op,
            branch_type_in    => cu_branch_type,
            mem_addr_sel_in   => cu_mem_addr_sel,
            mem_read_in       => cu_mem_read,
            mem_write_in      => cu_mem_write,
            reg_write_in      => cu_reg_write,
            wb_sel_in         => cu_wb_sel,
            out_enable_in     => cu_out_enable,
            is_hlt_in         => cu_is_hlt,
            is_swap_in        => cu_is_swap,
            pc_from_mem_in    => cu_pc_from_mem,
            is_rti_in         => cu_is_rti,
            pred_taken_in     => pred_taken_d,
            pred_target_in    => pred_target_d,
            pc12_in           => pc_d(11 downto 0),
            valid_out         => valid_e1,
            data1_out         => data1_e1,
            data2_out         => data2_e1,
            addr_a_out        => addr_a_e1,
            rdst_out          => rdst_e1,
            rsrc2_out         => rsrc2_e1,
            int_index_out     => int_index_e1,
            use_src_a_out     => use_src_a_e1,
            use_src_b_out     => use_src_b_e1,
            op_b_sel_out      => op_b_sel_e1,
            sign_ext_out      => sign_ext_e1,
            alu_op_out        => alu_op_e1,
            flag_write_out    => flag_write_e1,
            concat_sel_out    => concat_sel_e1,
            addr_base_sel_out => addr_base_sel_e1,
            sp_write_out      => sp_write_e1,
            sp_op_out         => sp_op_e1,
            branch_type_out   => branch_type_e1,
            mem_addr_sel_out  => mem_addr_sel_e1,
            mem_read_out      => mem_read_e1,
            mem_write_out     => mem_write_e1,
            reg_write_out     => reg_write_e1,
            wb_sel_out        => wb_sel_e1,
            out_enable_out    => out_enable_e1,
            is_hlt_out        => is_hlt_e1,
            is_swap_out       => is_swap_e1,
            pc_from_mem_out   => pc_from_mem_e1,
            is_rti_out        => is_rti_e1,
            pred_taken_out    => pred_taken_e1,
            pred_target_out   => pred_target_e1,
            pc12_out          => pc12_e1
        );

    u_fwd : entity work.forwarding_unit
        port map (
            addr_a_e1    => addr_a_e1,
            addr_b_e1    => rsrc2_e1,
            use_src_a_e1 => use_src_a_e1,
            use_src_b_e1 => use_src_b_e1,
            valid_e2     => valid_e2,
            reg_write_e2 => reg_write_e2,
            mem_read_e2  => mem_read_e2,
            is_swap_e2   => is_swap_e2,
            rdst_e2      => rdst_e2,
            valid_m      => valid_m,
            reg_write_m  => reg_write_m,
            mem_read_m   => mem_read_m,
            is_swap_m    => is_swap_m,
            rdst_m       => rdst_m,
            valid_wb     => valid_wb,
            reg_write_wb => reg_write_wb,
            waddr_wb     => rf_waddr_wb,
            fwd_a_sel    => fwd_a_sel,
            fwd_b_sel    => fwd_b_sel
        );

    u_e1_dp : entity work.execute1_datapath
        port map (
            data1_in    => data1_e1,
            data2_in    => data2_e1,
            ram_q_imm   => e1_ram_q_imm,
            in_port     => in_port,
            ccr_in      => ccr_cur,
            fwd_e1e2    => e1_r_e2,
            fwd_e2m     => e1_r_m,
            fwd_wb      => rf_wdata_wb,
            op_b_sel    => op_b_sel_e1,
            sign_ext    => sign_ext_e1,
            fwd_a_sel   => fwd_a_sel,
            fwd_b_sel   => fwd_b_sel,
            alu_op      => alu_op_e1,
            concat_sel  => concat_sel_e1,
            e1_result   => e1_result,
            op_b_out    => e1_op_b,
            imm_ext_out => e1_imm_ext,
            alu_c       => alu_c,
            alu_n       => alu_n,
            alu_z       => alu_z
        );

    e1_flag_we <= valid_e1 and pipe_advance and (not e2_mispredict) and
                  (flag_write_e1(2) or flag_write_e1(1) or flag_write_e1(0));

    u_ccr : entity work.ccr
        port map (
            clk            => cpu_clk,
            reset          => reset,
            rti_restore_en => rti_restore_en,
            rti_flags_in   => rti_flags_wb,
            br_clear_en    => br_clear_en,
            br_clear_mask  => br_clear_mask,
            e1_flag_we     => e1_flag_we,
            e1_flag_mask   => flag_write_e1,
            alu_c          => alu_c,
            alu_n          => alu_n,
            alu_z          => alu_z,
            ccr_out        => ccr_cur
        );

    e1e2_en    <= pipe_advance;
    e1e2_flush <= e2_mispredict;

    u_e1e2_reg : entity work.e1e2_reg
        port map (
            clk               => cpu_clk,
            reset             => reset,
            flush             => e1e2_flush,
            en                => e1e2_en,
            valid_in          => valid_e1,
            e1_r_in           => e1_result,
            op_b_in           => e1_op_b,
            imm_ext_in        => e1_imm_ext,
            rdst_in           => rdst_e1,
            rsrc2_in          => rsrc2_e1,
            int_index_in      => int_index_e1,
            concat_sel_in     => concat_sel_e1,
            addr_base_sel_in  => addr_base_sel_e1,
            sp_write_in       => sp_write_e1,
            sp_op_in          => sp_op_e1,
            branch_type_in    => branch_type_e1,
            mem_addr_sel_in   => mem_addr_sel_e1,
            mem_read_in       => mem_read_e1,
            mem_write_in      => mem_write_e1,
            reg_write_in      => reg_write_e1,
            wb_sel_in         => wb_sel_e1,
            out_enable_in     => out_enable_e1,
            is_hlt_in         => is_hlt_e1,
            is_swap_in        => is_swap_e1,
            pc_from_mem_in    => pc_from_mem_e1,
            is_rti_in         => is_rti_e1,
            pred_taken_in     => pred_taken_e1,
            pc12_in           => pc12_e1,
            valid_out         => valid_e2,
            e1_r_out          => e1_r_e2,
            op_b_out          => op_b_e2,
            imm_ext_out       => imm_ext_e2,
            rdst_out          => rdst_e2,
            rsrc2_out         => rsrc2_e2,
            int_index_out     => int_index_e2,
            concat_sel_out    => concat_sel_e2,
            addr_base_sel_out => addr_base_sel_e2,
            sp_write_out      => sp_write_e2,
            sp_op_out         => sp_op_e2,
            branch_type_out   => branch_type_e2,
            mem_addr_sel_out  => mem_addr_sel_e2,
            mem_read_out      => mem_read_e2,
            mem_write_out     => mem_write_e2,
            reg_write_out     => reg_write_e2,
            wb_sel_out        => wb_sel_e2,
            out_enable_out    => out_enable_e2,
            is_hlt_out        => is_hlt_e2,
            is_swap_out       => is_swap_e2,
            pc_from_mem_out   => pc_from_mem_e2,
            is_rti_out        => is_rti_e2,
            pred_taken_out    => pred_taken_e2,
            pc12_out          => pc12_e2
        );

    u_e2_dp : entity work.execute2_datapath
        port map (
            e1_r_in       => e1_r_e2,
            op_b_in       => op_b_e2,
            imm_e2_in     => imm_ext_e2,
            addr_base_sel => addr_base_sel_e2,
            e2_addr_out   => e2_addr_calc
        );

    e2_sp_write_eff <= valid_e2 and sp_write_e2 and pipe_advance;

    u_sp : entity work.stack_pointer
        port map (
            clk        => cpu_clk,
            reset      => reset,
            sp_write   => e2_sp_write_eff,
            sp_op      => sp_op_e2,
            ext_sp_dec => ext_sp_dec,
            sp_out     => sp_cur,
            sp_eff_out => sp_eff_e2
        );

    u_branch : entity work.branch_unit
        port map (
            valid_e2       => valid_e2,
            branch_type_e2 => branch_type_e2,
            ccr_in         => ccr_cur,
            branch_taken   => e2_branch_taken,
            br_clear_en    => br_clear_en,
            br_clear_mask  => br_clear_mask
        );

    e2m_en <= pipe_advance;

    u_e2m_reg : entity work.e2m_reg
        port map (
            clk              => cpu_clk,
            reset            => reset,
            flush            => '0',
            en               => e2m_en,
            valid_in         => valid_e2,
            e1_r_in          => e1_r_e2,
            op_b_in          => op_b_e2,
            e2_addr_in       => e2_addr_calc,
            sp_eff_in        => sp_eff_e2(11 downto 0),
            rdst_in          => rdst_e2,
            rsrc2_in         => rsrc2_e2,
            int_index_in     => int_index_e2,
            concat_sel_in    => concat_sel_e2,
            mem_addr_sel_in  => mem_addr_sel_e2,
            mem_read_in      => mem_read_e2,
            mem_write_in     => mem_write_e2,
            reg_write_in     => reg_write_e2,
            wb_sel_in        => wb_sel_e2,
            out_enable_in    => out_enable_e2,
            is_hlt_in        => is_hlt_e2,
            is_swap_in       => is_swap_e2,
            pc_from_mem_in   => pc_from_mem_e2,
            is_rti_in        => is_rti_e2,
            valid_out        => valid_m,
            e1_r_out         => e1_r_m,
            op_b_out         => op_b_m,
            e2_addr_out      => e2_addr_m,
            sp_eff_out       => sp_eff_m,
            rdst_out         => rdst_m,
            rsrc2_out        => rsrc2_m,
            int_index_out    => int_index_m,
            concat_sel_out   => concat_sel_m,
            mem_addr_sel_out => mem_addr_sel_m,
            mem_read_out     => mem_read_m,
            mem_write_out    => mem_write_m,
            reg_write_out    => reg_write_m,
            wb_sel_out       => wb_sel_m,
            out_enable_out   => out_enable_m,
            is_hlt_out       => is_hlt_m,
            is_swap_out      => is_swap_m,
            pc_from_mem_out  => pc_from_mem_m,
            is_rti_out       => is_rti_m
        );

    u_sw_int_fsm : entity work.software_int_fsm
        port map (
            clk             => cpu_clk,
            reset           => reset,
            valid_m         => valid_m,
            concat_sel_m    => concat_sel_m,
            mem_read_in     => mem_read_m,
            mem_write_in    => mem_write_m,
            mem_read_eff    => mem_read_eff_m,
            mem_write_eff   => mem_write_eff_m,
            index_addr_sel  => index_addr_sel_m,
            hold_e2m        => hold_e2m,
            bubble_mwb      => bubble_mwb,
            sw_int_entering => sw_int_entering
        );

    mwb_en <= not hold_mwb;

    u_mwb_reg : entity work.mwb_reg
        port map (
            clk             => cpu_clk,
            reset           => reset,
            flush           => bubble_mwb,
            en              => mwb_en,
            valid_in        => valid_m,
            e1_r_in         => e1_r_m,
            op_b_in         => op_b_m,
            rdst_in         => rdst_m,
            rsrc2_in        => rsrc2_m,
            reg_write_in    => reg_write_m,
            wb_sel_in       => wb_sel_m,
            out_enable_in   => out_enable_m,
            is_hlt_in       => is_hlt_m,
            is_swap_in      => is_swap_m,
            pc_from_mem_in  => pc_from_mem_m,
            is_rti_in       => is_rti_m,
            valid_out       => valid_wb,
            e1_r_out        => e1_r_wb,
            op_b_out        => op_b_wb,
            rdst_out        => rdst_wb,
            rsrc2_out       => rsrc2_wb,
            reg_write_out   => reg_write_wb,
            wb_sel_out      => wb_sel_wb,
            out_enable_out  => out_enable_wb,
            is_hlt_out      => is_hlt_wb,
            is_swap_out     => is_swap_wb,
            pc_from_mem_out => pc_from_mem_wb,
            is_rti_out      => is_rti_wb
        );

    u_swap_fsm : entity work.swap_fsm
        port map (
            clk            => cpu_clk,
            reset          => reset,
            valid_wb       => valid_wb,
            is_swap_wb     => is_swap_wb,
            wb_sel_in      => wb_sel_wb,
            wb_sel_eff     => wb_sel_eff,
            write_addr_sel => write_addr_sel_wb,
            hold_mwb       => hold_mwb,
            swap_block_d   => swap_block_d
        );

    u_wb : entity work.writeback_unit
        port map (
            clk            => cpu_clk,
            reset          => reset,
            valid_wb       => valid_wb,
            e1_r_wb        => e1_r_wb,
            op_b_wb        => op_b_wb,
            ram_q_wb       => ram_q,
            rdst_wb        => rdst_wb,
            rsrc2_wb       => rsrc2_wb,
            wb_sel_eff     => wb_sel_eff,
            write_addr_sel => write_addr_sel_wb,
            reg_write_wb   => reg_write_wb,
            out_enable_wb  => out_enable_wb,
            pc_from_mem_wb => pc_from_mem_wb,
            is_rti_wb      => is_rti_wb,
            rf_we_out      => rf_we_wb,
            rf_waddr_out   => rf_waddr_wb,
            rf_wdata_out   => rf_wdata_wb,
            wb_pc_load     => wb_pc_load,
            wb_pc_target   => wb_pc_target,
            rti_restore_en => rti_restore_en,
            rti_flags_out  => rti_flags_wb,
            out_port_out   => out_port_s
        );

    out_port <= out_port_s;

end architecture rtl;
