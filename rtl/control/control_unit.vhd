library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity control_unit is
    port (
        opcode        : in  std_logic_vector(4 downto 0);
        read_addr1_sel : out std_logic;
        operand_a_sel  : out std_logic;
        use_source_a   : out std_logic;
        use_source_b   : out std_logic;
        has_imm        : out std_logic;
        operand_b_sel  : out std_logic_vector(2 downto 0);
        sign_ext       : out std_logic;
        alu_op         : out std_logic_vector(3 downto 0);
        flag_write     : out std_logic_vector(2 downto 0);
        concat_sel     : out std_logic;
        addr_base_sel  : out std_logic;
        sp_write       : out std_logic;
        sp_op          : out std_logic;
        branch_type    : out std_logic_vector(2 downto 0);
        mem_addr_sel   : out std_logic;
        mem_read       : out std_logic;
        mem_write      : out std_logic;
        reg_write      : out std_logic;
        wb_sel         : out std_logic_vector(1 downto 0);
        out_enable     : out std_logic;
        is_hlt         : out std_logic;
        is_swap        : out std_logic;
        pc_from_mem    : out std_logic;
        is_rti         : out std_logic
    );
end entity control_unit;

architecture rtl of control_unit is
begin

    process(opcode)
    begin
        read_addr1_sel <= '0';
        operand_a_sel  <= '0';
        use_source_a   <= '0';
        use_source_b   <= '0';
        has_imm        <= '0';
        operand_b_sel  <= OPB_DATA2;
        sign_ext       <= '0';
        alu_op         <= ALU_PASS_A;
        flag_write     <= "000";
        concat_sel     <= '0';
        addr_base_sel  <= '0';
        sp_write       <= '0';
        sp_op          <= '0';
        branch_type    <= BR_NONE;
        mem_addr_sel   <= '0';
        mem_read       <= '0';
        mem_write      <= '0';
        reg_write      <= '0';
        wb_sel         <= WB_E1_R;
        out_enable     <= '0';
        is_hlt         <= '0';
        is_swap        <= '0';
        pc_from_mem    <= '0';
        is_rti         <= '0';

        case opcode is
            when OP_NOP =>
                null;

            when OP_HLT =>
                is_hlt <= '1';

            when OP_SETC =>
                alu_op     <= ALU_SETC;
                flag_write <= "100";

            when OP_NOT =>
                read_addr1_sel <= '1';
                use_source_a   <= '1';
                alu_op         <= ALU_NOT;
                flag_write     <= "011";
                reg_write      <= '1';

            when OP_INC =>
                read_addr1_sel <= '1';
                use_source_a   <= '1';
                operand_b_sel  <= OPB_CONST1;
                alu_op         <= ALU_ADD;
                flag_write     <= "111";
                reg_write      <= '1';

            when OP_OUT =>
                use_source_a <= '1';
                out_enable   <= '1';

            when OP_IN =>
                operand_b_sel <= OPB_INPORT;
                alu_op        <= ALU_PASS_B;
                reg_write     <= '1';

            when OP_MOV =>
                use_source_a <= '1';
                reg_write    <= '1';

            when OP_SWAP =>
                read_addr1_sel <= '1';
                use_source_a   <= '1';
                use_source_b   <= '1';
                reg_write      <= '1';
                is_swap        <= '1';

            when OP_ADD =>
                use_source_a <= '1';
                use_source_b <= '1';
                alu_op       <= ALU_ADD;
                flag_write   <= "111";
                reg_write    <= '1';

            when OP_SUB =>
                use_source_a <= '1';
                use_source_b <= '1';
                alu_op       <= ALU_SUB;
                flag_write   <= "111";
                reg_write    <= '1';

            when OP_AND =>
                use_source_a <= '1';
                use_source_b <= '1';
                alu_op       <= ALU_AND;
                flag_write   <= "011";
                reg_write    <= '1';

            when OP_IADD =>
                use_source_a  <= '1';
                has_imm       <= '1';
                operand_b_sel <= OPB_IMM;
                sign_ext      <= '1';
                alu_op        <= ALU_ADD;
                flag_write    <= "111";
                reg_write     <= '1';

            when OP_CMP =>
                use_source_a <= '1';
                use_source_b <= '1';
                alu_op       <= ALU_SUB;
                flag_write   <= "111";

            when OP_SHR =>
                read_addr1_sel <= '1';
                use_source_a   <= '1';
                has_imm        <= '1';
                operand_b_sel  <= OPB_IMM;
                alu_op         <= ALU_SHR;
                flag_write     <= "011";
                reg_write      <= '1';

            when OP_SHL =>
                read_addr1_sel <= '1';
                use_source_a   <= '1';
                has_imm        <= '1';
                operand_b_sel  <= OPB_IMM;
                alu_op         <= ALU_SHL;
                flag_write     <= "111";
                reg_write      <= '1';

            when OP_PUSH =>
                use_source_a <= '1';
                sp_write     <= '1';
                sp_op        <= '0';
                mem_addr_sel <= '1';
                mem_write    <= '1';

            when OP_POP =>
                sp_write     <= '1';
                sp_op        <= '1';
                mem_addr_sel <= '1';
                mem_read     <= '1';
                reg_write    <= '1';
                wb_sel       <= WB_RAM;

            when OP_LDM =>
                has_imm       <= '1';
                operand_b_sel <= OPB_IMM;
                alu_op        <= ALU_PASS_B;
                reg_write     <= '1';

            when OP_LDD =>
                use_source_a <= '1';
                has_imm      <= '1';
                sign_ext     <= '1';
                mem_read     <= '1';
                reg_write    <= '1';
                wb_sel       <= WB_RAM;

            when OP_STD =>
                use_source_a  <= '1';
                use_source_b  <= '1';
                has_imm       <= '1';
                sign_ext      <= '1';
                addr_base_sel <= '1';
                mem_write     <= '1';

            when OP_JZ =>
                has_imm     <= '1';
                branch_type <= BR_JZ;

            when OP_JN =>
                has_imm     <= '1';
                branch_type <= BR_JN;

            when OP_JC =>
                has_imm     <= '1';
                branch_type <= BR_JC;

            when OP_JMP =>
                has_imm     <= '1';
                branch_type <= BR_UNCOND;

            when OP_CALL =>
                operand_a_sel <= '1';
                has_imm       <= '1';
                operand_b_sel <= OPB_CONST2;
                alu_op        <= ALU_ADD;
                sp_write      <= '1';
                sp_op         <= '0';
                branch_type   <= BR_UNCOND;
                mem_addr_sel  <= '1';
                mem_write     <= '1';

            when OP_RET =>
                sp_write     <= '1';
                sp_op        <= '1';
                mem_addr_sel <= '1';
                mem_read     <= '1';
                pc_from_mem  <= '1';

            when OP_INT =>
                operand_a_sel <= '1';
                operand_b_sel <= OPB_CONST1;
                alu_op        <= ALU_ADD;
                concat_sel    <= '1';
                sp_write      <= '1';
                sp_op         <= '0';
                mem_addr_sel  <= '1';
                pc_from_mem   <= '1';

            when OP_RTI =>
                sp_write     <= '1';
                sp_op        <= '1';
                mem_addr_sel <= '1';
                mem_read     <= '1';
                pc_from_mem  <= '1';
                is_rti       <= '1';

            when others =>
                null;
        end case;
    end process;

end architecture rtl;
