library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity reset_fsm is
    port (
        clk          : in  std_logic;
        reset        : in  std_logic;
        rst_addr_sel : out std_logic;
        rst_mem_read : out std_logic;
        rst_pc_load  : out std_logic;
        rst_done     : out std_logic
    );
end entity reset_fsm;

architecture rtl of reset_fsm is
    type rst_state_t is (ST_RST_ACTIVE, ST_RST_READ_VEC, ST_RST_LOAD_PC, ST_RST_DONE);
    signal state_r : rst_state_t;
begin

    process(clk, reset)
    begin
        if reset = '1' then
            state_r <= ST_RST_ACTIVE;
        elsif rising_edge(clk) then
            case state_r is
                when ST_RST_ACTIVE =>
                    state_r <= ST_RST_READ_VEC;
                when ST_RST_READ_VEC =>
                    state_r <= ST_RST_LOAD_PC;
                when ST_RST_LOAD_PC =>
                    state_r <= ST_RST_DONE;
                when ST_RST_DONE =>
                    state_r <= ST_RST_DONE;
            end case;
        end if;
    end process;

    process(state_r)
    begin
        rst_addr_sel <= '0';
        rst_mem_read <= '0';
        rst_pc_load  <= '0';
        rst_done     <= '0';

        case state_r is
            when ST_RST_ACTIVE =>
                rst_addr_sel <= '1';
            when ST_RST_READ_VEC =>
                rst_addr_sel <= '1';
                rst_mem_read <= '1';
            when ST_RST_LOAD_PC =>
                rst_pc_load  <= '1';
            when ST_RST_DONE =>
                rst_done     <= '1';
        end case;
    end process;

end architecture rtl;
