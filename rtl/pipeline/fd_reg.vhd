library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity fd_reg is
    port (
        clk       : in  std_logic;
        reset     : in  std_logic;
        flush     : in  std_logic;
        en        : in  std_logic;
        valid_in       : in  std_logic;
        pc_in          : in  std_logic_vector(31 downto 0);
        pred_taken_in  : in  std_logic := '0';
        pred_target_in : in  std_logic_vector(11 downto 0) := (others => '0');
        valid_out      : out std_logic;
        pc_out         : out std_logic_vector(31 downto 0);
        pred_taken_out : out std_logic;
        pred_target_out: out std_logic_vector(11 downto 0)
    );
end entity fd_reg;

architecture rtl of fd_reg is
    signal valid_r       : std_logic;
    signal pc_r          : std_logic_vector(31 downto 0) := (others => '0');
    signal pred_taken_r  : std_logic := '0';
    signal pred_target_r : std_logic_vector(11 downto 0) := (others => '0');
begin

    process(clk, reset)
    begin
        if reset = '1' then
            valid_r <= '0';
        elsif rising_edge(clk) then
            if flush = '1' then
                valid_r <= '0';
            elsif en = '1' then
                valid_r <= valid_in;
            end if;
        end if;
    end process;

    process(clk)
    begin
        if rising_edge(clk) then
            if (flush = '0') and (en = '1') then
                pc_r          <= pc_in;
                pred_taken_r  <= pred_taken_in;
                pred_target_r <= pred_target_in;
            end if;
        end if;
    end process;

    valid_out       <= valid_r;
    pc_out          <= pc_r;
    pred_taken_out  <= pred_taken_r;
    pred_target_out <= pred_target_r;

end architecture rtl;
