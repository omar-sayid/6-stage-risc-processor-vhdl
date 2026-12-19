library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

package cpu_pkg is

    constant DATA_WIDTH    : integer := 32;
    constant ADDR_WIDTH    : integer := 12;
    constant REG_ADDR_W    : integer := 3;
    constant RAM_DEPTH     : integer := 4096;
    constant SP_RESET_VAL  : std_logic_vector(31 downto 0) := x"00000FFF";

    constant OP_NOP  : std_logic_vector(4 downto 0) := "00000";
    constant OP_HLT  : std_logic_vector(4 downto 0) := "00001";
    constant OP_SETC : std_logic_vector(4 downto 0) := "00010";
    constant OP_NOT  : std_logic_vector(4 downto 0) := "00011";
    constant OP_INC  : std_logic_vector(4 downto 0) := "00100";
    constant OP_OUT  : std_logic_vector(4 downto 0) := "00101";
    constant OP_IN   : std_logic_vector(4 downto 0) := "00110";
    constant OP_MOV  : std_logic_vector(4 downto 0) := "00111";
    constant OP_SWAP : std_logic_vector(4 downto 0) := "01000";
    constant OP_ADD  : std_logic_vector(4 downto 0) := "01001";
    constant OP_SUB  : std_logic_vector(4 downto 0) := "01010";
    constant OP_AND  : std_logic_vector(4 downto 0) := "01011";
    constant OP_IADD : std_logic_vector(4 downto 0) := "01100";
    constant OP_CMP  : std_logic_vector(4 downto 0) := "01101";
    constant OP_SHR  : std_logic_vector(4 downto 0) := "01110";
    constant OP_SHL  : std_logic_vector(4 downto 0) := "01111";
    constant OP_PUSH : std_logic_vector(4 downto 0) := "10000";
    constant OP_POP  : std_logic_vector(4 downto 0) := "10001";
    constant OP_LDM  : std_logic_vector(4 downto 0) := "10010";
    constant OP_LDD  : std_logic_vector(4 downto 0) := "10011";
    constant OP_STD  : std_logic_vector(4 downto 0) := "10100";
    constant OP_JZ   : std_logic_vector(4 downto 0) := "10101";
    constant OP_JN   : std_logic_vector(4 downto 0) := "10110";
    constant OP_JC   : std_logic_vector(4 downto 0) := "10111";
    constant OP_JMP  : std_logic_vector(4 downto 0) := "11000";
    constant OP_CALL : std_logic_vector(4 downto 0) := "11001";
    constant OP_RET  : std_logic_vector(4 downto 0) := "11010";
    constant OP_INT  : std_logic_vector(4 downto 0) := "11011";
    constant OP_RTI  : std_logic_vector(4 downto 0) := "11100";

    constant ALU_PASS_A : std_logic_vector(3 downto 0) := "0000";
    constant ALU_PASS_B : std_logic_vector(3 downto 0) := "0001";
    constant ALU_NOT    : std_logic_vector(3 downto 0) := "0010";
    constant ALU_ADD    : std_logic_vector(3 downto 0) := "0011";
    constant ALU_SUB    : std_logic_vector(3 downto 0) := "0100";
    constant ALU_AND    : std_logic_vector(3 downto 0) := "0101";
    constant ALU_SHR    : std_logic_vector(3 downto 0) := "0110";
    constant ALU_SHL    : std_logic_vector(3 downto 0) := "0111";
    constant ALU_SETC   : std_logic_vector(3 downto 0) := "1000";

    constant OPB_DATA2  : std_logic_vector(2 downto 0) := "000";
    constant OPB_IMM    : std_logic_vector(2 downto 0) := "001";
    constant OPB_CONST1 : std_logic_vector(2 downto 0) := "010";
    constant OPB_CONST2 : std_logic_vector(2 downto 0) := "011";
    constant OPB_INPORT : std_logic_vector(2 downto 0) := "100";

    constant FWD_NONE : std_logic_vector(1 downto 0) := "00";
    constant FWD_E1E2 : std_logic_vector(1 downto 0) := "01";
    constant FWD_E2M  : std_logic_vector(1 downto 0) := "10";
    constant FWD_WB   : std_logic_vector(1 downto 0) := "11";

    constant BR_NONE : std_logic_vector(2 downto 0) := "000";
    constant BR_JZ   : std_logic_vector(2 downto 0) := "001";
    constant BR_JN   : std_logic_vector(2 downto 0) := "010";
    constant BR_JC   : std_logic_vector(2 downto 0) := "011";
    constant BR_UNCOND : std_logic_vector(2 downto 0) := "100";

    constant WB_E1_R : std_logic_vector(1 downto 0) := "00";
    constant WB_OP_B : std_logic_vector(1 downto 0) := "01";
    constant WB_RAM  : std_logic_vector(1 downto 0) := "10";

    constant EXT_ADDR_NORM : std_logic_vector(1 downto 0) := "00";
    constant EXT_ADDR_SP   : std_logic_vector(1 downto 0) := "01";
    constant EXT_ADDR_ONE  : std_logic_vector(1 downto 0) := "10";

    type reg_file_array_t is array (0 to 7) of std_logic_vector(31 downto 0);

end package cpu_pkg;
