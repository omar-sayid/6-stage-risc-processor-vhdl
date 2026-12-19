library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
-- synthesis translate_off
use STD.TEXTIO.ALL;
-- synthesis translate_on
use work.cpu_pkg.all;

entity memory is
    generic (
        MEM_INIT_FILE : string := "";
        MIF_INIT_FILE : string := "program.mif"
    );
    port (
        clk  : in  std_logic;
        ce   : in  std_logic;
        we   : in  std_logic;
        addr : in  std_logic_vector(11 downto 0);
        din  : in  std_logic_vector(31 downto 0);
        q    : out std_logic_vector(31 downto 0)
    );
end entity memory;

architecture rtl of memory is
    type ram_array_t is array (0 to RAM_DEPTH - 1) of std_logic_vector(31 downto 0);

    -- synthesis translate_off
    function hex_char_to_slv(c : character) return std_logic_vector is
    begin
        case c is
            when '0' => return "0000";
            when '1' => return "0001";
            when '2' => return "0010";
            when '3' => return "0011";
            when '4' => return "0100";
            when '5' => return "0101";
            when '6' => return "0110";
            when '7' => return "0111";
            when '8' => return "1000";
            when '9' => return "1001";
            when 'A' | 'a' => return "1010";
            when 'B' | 'b' => return "1011";
            when 'C' | 'c' => return "1100";
            when 'D' | 'd' => return "1101";
            when 'E' | 'e' => return "1110";
            when 'F' | 'f' => return "1111";
            when others => return "0000";
        end case;
    end function;

    impure function init_ram_from_file(filename : string) return ram_array_t is
        file mem_file  : text;
        variable status : file_open_status;
        variable l      : line;
        variable s      : string(1 to 8);
        variable word   : std_logic_vector(31 downto 0);
        variable ram_v  : ram_array_t := (others => (others => '0'));
        variable idx    : integer := 0;
    begin
        if filename'length > 0 then
            file_open(status, mem_file, filename, read_mode);
            if status = open_ok then
                while (not endfile(mem_file)) and (idx < RAM_DEPTH) loop
                    readline(mem_file, l);
                    if l'length >= 8 then
                        read(l, s);
                        for k in 0 to 7 loop
                            word(31 - k*4 downto 28 - k*4) := hex_char_to_slv(s(k + 1));
                        end loop;
                        ram_v(idx) := word;
                        idx := idx + 1;
                    end if;
                end loop;
                file_close(mem_file);
            else
                report "memory.vhd: Could not open MEM_INIT_FILE: " & filename severity warning;
            end if;
        end if;
        return ram_v;
    end function;
    -- synthesis translate_on

    signal ram_mem : ram_array_t
    -- synthesis translate_off
        := init_ram_from_file(MEM_INIT_FILE)
    -- synthesis translate_on
    ;

    attribute ramstyle      : string;
    attribute ramstyle      of ram_mem : signal is "M10K";
    attribute ram_init_file : string;
    attribute ram_init_file of ram_mem : signal is MIF_INIT_FILE;

    signal q_reg : std_logic_vector(31 downto 0) := (others => '0');
begin

    process(clk)
    begin
        if rising_edge(clk) then
            if ce = '1' then
                if we = '1' then
                    ram_mem(to_integer(unsigned(addr))) <= din;
                end if;
                q_reg <= ram_mem(to_integer(unsigned(addr)));
            end if;
        end if;
    end process;

    q <= q_reg;

end architecture rtl;
