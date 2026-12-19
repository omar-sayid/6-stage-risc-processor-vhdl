library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
-- synthesis read_comments_as_HDL on
-- library altera_mf;
-- use altera_mf.altera_mf_components.all;
-- synthesis read_comments_as_HDL off

entity clock_control is
    port (
        clk_in       : in  std_logic;
        reset        : in  std_logic;
        hlt_wb_valid : in  std_logic;
        cpu_clk      : out std_logic;
        halted_out   : out std_logic
    );
end entity clock_control;

architecture rtl of clock_control is
    signal halted_reg  : std_logic := '0';
    signal clk_en_in   : std_logic;
    -- synthesis translate_off
    signal clk_en_sync : std_logic := '1';
    -- synthesis translate_on
    -- synthesis read_comments_as_HDL on
    -- signal inclk_bus   : std_logic_vector(3 downto 0);
    -- synthesis read_comments_as_HDL off
begin

    process(clk_in, reset)
    begin
        if reset = '1' then
            halted_reg <= '0';
        elsif rising_edge(clk_in) then
            if hlt_wb_valid = '1' then
                halted_reg <= '1';
            end if;
        end if;
    end process;

    clk_en_in  <= not halted_reg;
    halted_out <= halted_reg;

    -- synthesis translate_off
    process(clk_in)
    begin
        if falling_edge(clk_in) then
            clk_en_sync <= clk_en_in;
        end if;
    end process;

    cpu_clk <= clk_in and clk_en_sync;
    -- synthesis translate_on

    -- synthesis read_comments_as_HDL on
    -- inclk_bus <= "000" & clk_in;
    -- u_altclkctrl : altclkctrl
    --     generic map (
    --         clock_type             => "Global Clock",
    --         ena_register_mode      => "falling edge",
    --         implement_in_les       => "OFF",
    --         intended_device_family => "Cyclone V",
    --         number_of_clocks       => 4,
    --         use_glitch_free_switch_over_implementation => "OFF"
    --     )
    --     port map (
    --         clkselect => "00",
    --         ena       => clk_en_in,
    --         inclk     => inclk_bus,
    --         outclk    => cpu_clk
    --     );
    -- synthesis read_comments_as_HDL off

end architecture rtl;
