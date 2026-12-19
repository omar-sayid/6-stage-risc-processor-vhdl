library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity pc_unit is
    port (
        clk              : in  std_logic;
        reset            : in  std_logic;
        rst_pc_load      : in  std_logic;
        ext_pc_load      : in  std_logic;
        wb_pc_load       : in  std_logic;
        e2_branch_taken  : in  std_logic;
        replay_en        : in  std_logic;
        pc_inc_en        : in  std_logic;
        bp_pred_taken    : in  std_logic := '0';
        bp_pred_target   : in  std_logic_vector(11 downto 0) := (others => '0');
        ram_q            : in  std_logic_vector(31 downto 0);
        wb_pc_target     : in  std_logic_vector(31 downto 0);
        e2_branch_target : in  std_logic_vector(31 downto 0);
        replay_pc        : in  std_logic_vector(31 downto 0);
        pc_out           : out std_logic_vector(31 downto 0)
    );
end entity pc_unit;

architecture rtl of pc_unit is
    signal pc_reg      : std_logic_vector(31 downto 0);
    signal pc_en       : std_logic;
    signal load_ram_q  : std_logic;
    signal pc_next     : std_logic_vector(31 downto 0);
begin

    load_ram_q <= rst_pc_load or ext_pc_load;
    pc_en      <= load_ram_q or wb_pc_load or e2_branch_taken or replay_en or pc_inc_en;

    process(load_ram_q, wb_pc_load, e2_branch_taken, replay_en,
            bp_pred_taken, bp_pred_target,
            ram_q, wb_pc_target, e2_branch_target, replay_pc, pc_reg)
    begin
        if load_ram_q = '1' then
            pc_next <= ram_q;
        elsif wb_pc_load = '1' then
            pc_next <= wb_pc_target;
        elsif e2_branch_taken = '1' then
            pc_next <= e2_branch_target;
        elsif replay_en = '1' then
            pc_next <= replay_pc;
        elsif bp_pred_taken = '1' then
            pc_next <= x"00000" & bp_pred_target;
        else
            pc_next <= std_logic_vector(unsigned(pc_reg) + 1);
        end if;
    end process;

    process(clk, reset)
    begin
        if reset = '1' then
            pc_reg <= (others => '0');
        elsif rising_edge(clk) then
            if pc_en = '1' then
                pc_reg <= pc_next;
            end if;
        end if;
    end process;

    pc_out <= pc_reg;

end architecture rtl;
