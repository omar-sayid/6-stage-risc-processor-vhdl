library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity branch_predictor is
    port (
        clk           : in  std_logic;
        reset         : in  std_logic;
        fetch_pc      : in  std_logic_vector(11 downto 0);
        pred_taken    : out std_logic;
        pred_target   : out std_logic_vector(11 downto 0);
        update_en     : in  std_logic;
        update_pc     : in  std_logic_vector(11 downto 0);
        update_taken  : in  std_logic;
        update_target : in  std_logic_vector(11 downto 0)
    );
end entity branch_predictor;

architecture rtl of branch_predictor is
    constant NUM_ENTRIES : integer := 16;

    type valid_arr_t  is array (0 to NUM_ENTRIES - 1) of std_logic;
    type tag_arr_t    is array (0 to NUM_ENTRIES - 1) of std_logic_vector(7 downto 0);
    type target_arr_t is array (0 to NUM_ENTRIES - 1) of std_logic_vector(11 downto 0);
    type state_arr_t  is array (0 to NUM_ENTRIES - 1) of std_logic_vector(1 downto 0);

    signal btb_valid  : valid_arr_t  := (others => '0');
    signal btb_tag    : tag_arr_t    := (others => (others => '0'));
    signal btb_target : target_arr_t := (others => (others => '0'));
    signal btb_state  : state_arr_t  := (others => "01");

    signal f_idx      : integer range 0 to NUM_ENTRIES - 1;
    signal f_tag      : std_logic_vector(7 downto 0);
    signal f_hit      : std_logic;
begin

    f_idx <= to_integer(unsigned(fetch_pc(3 downto 0)));
    f_tag <= fetch_pc(11 downto 4);

    f_hit <= '1' when (btb_valid(f_idx) = '1') and (btb_tag(f_idx) = f_tag) else '0';

    pred_taken  <= f_hit and btb_state(f_idx)(1);
    pred_target <= btb_target(f_idx);

    process(clk, reset)
        variable u_idx : integer range 0 to NUM_ENTRIES - 1;
        variable u_tag : std_logic_vector(7 downto 0);
        variable cur_s : std_logic_vector(1 downto 0);
    begin
        if reset = '1' then
            for i in 0 to NUM_ENTRIES - 1 loop
                btb_valid(i) <= '0';
                btb_state(i) <= "01";
            end loop;
        elsif rising_edge(clk) then
            if update_en = '1' then
                u_idx := to_integer(unsigned(update_pc(3 downto 0)));
                u_tag := update_pc(11 downto 4);

                if (btb_valid(u_idx) = '1') and (btb_tag(u_idx) = u_tag) then
                    cur_s := btb_state(u_idx);
                    if update_taken = '1' then
                        case cur_s is
                            when "00"   => btb_state(u_idx) <= "01";
                            when "01"   => btb_state(u_idx) <= "10";
                            when others => btb_state(u_idx) <= "11";
                        end case;
                        btb_target(u_idx) <= update_target;
                    else
                        case cur_s is
                            when "11"   => btb_state(u_idx) <= "10";
                            when "10"   => btb_state(u_idx) <= "01";
                            when others => btb_state(u_idx) <= "00";
                        end case;
                    end if;
                else
                    btb_valid(u_idx)  <= '1';
                    btb_tag(u_idx)    <= u_tag;
                    btb_target(u_idx) <= update_target;
                    if update_taken = '1' then
                        btb_state(u_idx) <= "10";
                    else
                        btb_state(u_idx) <= "00";
                    end if;
                end if;
            end if;
        end if;
    end process;

end architecture rtl;
