library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity alu is
    port (
        op_a   : in  std_logic_vector(31 downto 0);
        op_b   : in  std_logic_vector(31 downto 0);
        alu_op : in  std_logic_vector(3 downto 0);
        result : out std_logic_vector(31 downto 0);
        flag_c : out std_logic;
        flag_n : out std_logic;
        flag_z : out std_logic
    );
end entity alu;

architecture rtl of alu is
    signal sub_mode : std_logic;
    signal b_eff    : std_logic_vector(31 downto 0);
    signal sum_ext  : unsigned(32 downto 0);

    signal is_shl   : std_logic;
    signal a_rev    : std_logic_vector(31 downto 0);
    signal sh_in    : std_logic_vector(31 downto 0);
    signal sh_raw   : std_logic_vector(32 downto 0);
    signal sh_rev   : std_logic_vector(31 downto 0);
    signal sh_res   : std_logic_vector(31 downto 0);
    signal sh_ge32  : std_logic;
    signal sh_eq32  : std_logic;
    signal shl_c    : std_logic;

    signal res_s    : std_logic_vector(31 downto 0);
begin

    sub_mode <= '1' when (alu_op = ALU_SUB) else '0';
    b_eff    <= (not op_b) when (sub_mode = '1') else op_b;
    sum_ext  <= ('0' & unsigned(op_a)) + ('0' & unsigned(b_eff)) + (x"00000000" & sub_mode);

    is_shl <= '1' when (alu_op = ALU_SHL) else '0';

    gen_rev : for i in 0 to 31 generate
        a_rev(i)  <= op_a(31 - i);
        sh_rev(i) <= sh_raw(32 - i);
    end generate gen_rev;

    sh_in   <= a_rev when (is_shl = '1') else op_a;
    sh_raw  <= std_logic_vector(shift_right(unsigned(sh_in & '0'), to_integer(unsigned(op_b(4 downto 0)))));
    sh_ge32 <= '0' when (op_b(15 downto 5) = "00000000000") else '1';
    sh_eq32 <= '1' when (op_b(15 downto 0) = x"0020") else '0';

    sh_res <= (others => '0') when (sh_ge32 = '1') else
              sh_rev          when (is_shl = '1') else
              sh_raw(32 downto 1);

    shl_c <= op_a(0)   when (sh_eq32 = '1') else
             '0'       when (sh_ge32 = '1') else
             sh_raw(0);

    process(op_a, op_b, alu_op, sum_ext, sh_res, shl_c)
    begin
        res_s  <= op_a;
        flag_c <= '0';

        case alu_op is
            when ALU_PASS_A =>
                res_s  <= op_a;
                flag_c <= '0';

            when ALU_PASS_B =>
                res_s  <= op_b;
                flag_c <= '0';

            when ALU_NOT =>
                res_s  <= not op_a;
                flag_c <= '0';

            when ALU_ADD | ALU_SUB =>
                res_s  <= std_logic_vector(sum_ext(31 downto 0));
                flag_c <= sum_ext(32);

            when ALU_AND =>
                res_s  <= op_a and op_b;
                flag_c <= '0';

            when ALU_SHR =>
                res_s  <= sh_res;
                flag_c <= '0';

            when ALU_SHL =>
                res_s  <= sh_res;
                flag_c <= shl_c;

            when ALU_SETC =>
                res_s  <= op_a;
                flag_c <= '1';

            when others =>
                res_s  <= op_a;
                flag_c <= '0';
        end case;
    end process;

    result <= res_s;
    flag_n <= res_s(31);
    flag_z <= '1' when (res_s = x"00000000") else '0';

end architecture rtl;
