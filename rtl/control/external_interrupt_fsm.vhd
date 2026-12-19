library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity external_interrupt_fsm is
    port (
        clk                 : in  std_logic;
        reset               : in  std_logic;
        intr_in             : in  std_logic;
        rst_done            : in  std_logic;
        pipeline_empty      : in  std_logic;
        sw_int_entering     : in  std_logic;
        rti_wb_valid        : in  std_logic;
        ext_block_new_fetch : out std_logic;
        ext_ram_busy        : out std_logic;
        ext_addr_sel        : out std_logic_vector(1 downto 0);
        ext_mem_write       : out std_logic;
        ext_mem_read        : out std_logic;
        ext_wdata_sel       : out std_logic;
        ext_sp_dec          : out std_logic;
        ext_pc_load         : out std_logic;
        interrupt_active    : out std_logic
    );
end entity external_interrupt_fsm;

architecture rtl of external_interrupt_fsm is
    type ext_state_t is (
        EXT_NORMAL,
        EXT_DRAIN,
        EXT_PUSH_CONTEXT,
        EXT_READ_VECTOR,
        EXT_LOAD_PC
    );

    signal state_r      : ext_state_t;
    signal intr_sync1   : std_logic;
    signal intr_sync2   : std_logic;
    signal intr_prev    : std_logic;
    signal intr_rise    : std_logic;
    signal int_active_r : std_logic;
begin

    intr_rise <= intr_sync2 and (not intr_prev);

    process(clk, reset)
    begin
        if reset = '1' then
            intr_sync1   <= '0';
            intr_sync2   <= '0';
            intr_prev    <= '0';
            int_active_r <= '0';
            state_r      <= EXT_NORMAL;
        elsif rising_edge(clk) then
            intr_sync1 <= intr_in;
            intr_sync2 <= intr_sync1;
            intr_prev  <= intr_sync2;

            if rti_wb_valid = '1' then
                int_active_r <= '0';
            elsif (sw_int_entering = '1') or (state_r = EXT_LOAD_PC) then
                int_active_r <= '1';
            end if;

            case state_r is
                when EXT_NORMAL =>
                    if (rst_done = '1') and (intr_rise = '1') and
                       (int_active_r = '0') and (sw_int_entering = '0') then
                        state_r <= EXT_DRAIN;
                    end if;

                when EXT_DRAIN =>
                    if sw_int_entering = '1' then
                        state_r <= EXT_NORMAL;
                    elsif pipeline_empty = '1' then
                        state_r <= EXT_PUSH_CONTEXT;
                    end if;

                when EXT_PUSH_CONTEXT =>
                    state_r <= EXT_READ_VECTOR;

                when EXT_READ_VECTOR =>
                    state_r <= EXT_LOAD_PC;

                when EXT_LOAD_PC =>
                    state_r <= EXT_NORMAL;
            end case;
        end if;
    end process;

    process(state_r)
    begin
        ext_block_new_fetch <= '0';
        ext_ram_busy        <= '0';
        ext_addr_sel        <= EXT_ADDR_NORM;
        ext_mem_write       <= '0';
        ext_mem_read        <= '0';
        ext_wdata_sel       <= '0';
        ext_sp_dec          <= '0';
        ext_pc_load         <= '0';

        case state_r is
            when EXT_NORMAL =>
                null;

            when EXT_DRAIN =>
                ext_block_new_fetch <= '1';

            when EXT_PUSH_CONTEXT =>
                ext_block_new_fetch <= '1';
                ext_ram_busy        <= '1';
                ext_addr_sel        <= EXT_ADDR_SP;
                ext_mem_write       <= '1';
                ext_wdata_sel       <= '1';
                ext_sp_dec          <= '1';

            when EXT_READ_VECTOR =>
                ext_block_new_fetch <= '1';
                ext_ram_busy        <= '1';
                ext_addr_sel        <= EXT_ADDR_ONE;
                ext_mem_read        <= '1';

            when EXT_LOAD_PC =>
                ext_block_new_fetch <= '1';
                ext_pc_load         <= '1';
        end case;
    end process;

    interrupt_active <= int_active_r;

end architecture rtl;
