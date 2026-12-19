library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity execute1_datapath is
    port (
        data1_in    : in  std_logic_vector(31 downto 0);
        data2_in    : in  std_logic_vector(31 downto 0);
        ram_q_imm   : in  std_logic_vector(15 downto 0);
        in_port     : in  std_logic_vector(31 downto 0);
        ccr_in      : in  std_logic_vector(3 downto 0);
        fwd_e1e2    : in  std_logic_vector(31 downto 0);
        fwd_e2m     : in  std_logic_vector(31 downto 0);
        fwd_wb      : in  std_logic_vector(31 downto 0);
        op_b_sel    : in  std_logic_vector(2 downto 0);
        sign_ext    : in  std_logic;
        fwd_a_sel   : in  std_logic_vector(1 downto 0);
        fwd_b_sel   : in  std_logic_vector(1 downto 0);
        alu_op      : in  std_logic_vector(3 downto 0);
        concat_sel  : in  std_logic;
        e1_result   : out std_logic_vector(31 downto 0);
        op_b_out    : out std_logic_vector(31 downto 0);
        imm_ext_out : out std_logic_vector(31 downto 0);
        alu_c       : out std_logic;
        alu_n       : out std_logic;
        alu_z       : out std_logic
    );
end entity execute1_datapath;

architecture rtl of execute1_datapath is
    signal sign_bit : std_logic;
    signal imm_ext  : std_logic_vector(31 downto 0);
    signal normal_b : std_logic_vector(31 downto 0);
    signal alu_in_a : std_logic_vector(31 downto 0);
    signal alu_in_b : std_logic_vector(31 downto 0);
    signal alu_res  : std_logic_vector(31 downto 0);
begin

    sign_bit    <= sign_ext and ram_q_imm(15);
    imm_ext     <= (31 downto 16 => sign_bit) & ram_q_imm;
    imm_ext_out <= imm_ext;

    process(op_b_sel, data2_in, ram_q_imm, sign_bit, in_port)
    begin
        case op_b_sel is
            when OPB_DATA2 =>
                normal_b <= data2_in;
            when OPB_IMM =>
                normal_b <= (31 downto 16 => sign_bit) & ram_q_imm;
            when OPB_CONST1 =>
                normal_b <= (31 downto 1 => '0') & '1';
            when OPB_CONST2 =>
                normal_b <= (31 downto 2 => '0') & "10";
            when OPB_INPORT =>
                normal_b <= in_port;
            when others =>
                normal_b <= data2_in;
        end case;
    end process;

    process(fwd_a_sel, data1_in, fwd_e1e2, fwd_e2m, fwd_wb)
    begin
        case fwd_a_sel is
            when work.cpu_pkg.FWD_E1E2 => alu_in_a <= fwd_e1e2;
            when work.cpu_pkg.FWD_E2M  => alu_in_a <= fwd_e2m;
            when work.cpu_pkg.FWD_WB   => alu_in_a <= fwd_wb;
            when others                => alu_in_a <= data1_in;
        end case;
    end process;

    process(fwd_b_sel, normal_b, fwd_e1e2, fwd_e2m, fwd_wb)
    begin
        case fwd_b_sel is
            when work.cpu_pkg.FWD_E1E2 => alu_in_b <= fwd_e1e2;
            when work.cpu_pkg.FWD_E2M  => alu_in_b <= fwd_e2m;
            when work.cpu_pkg.FWD_WB   => alu_in_b <= fwd_wb;
            when others                => alu_in_b <= normal_b;
        end case;
    end process;

    op_b_out <= alu_in_b;

    u_alu : entity work.alu
        port map (
            op_a   => alu_in_a,
            op_b   => alu_in_b,
            alu_op => alu_op,
            result => alu_res,
            flag_c => alu_c,
            flag_n => alu_n,
            flag_z => alu_z
        );

    e1_result <= (alu_res(27 downto 0) & ccr_in) when (concat_sel = '1') else alu_res;

end architecture rtl;
