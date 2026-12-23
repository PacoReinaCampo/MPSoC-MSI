--
--  File Name:         MemorySupportPkg.vhd
--  Design Unit Name:  MemorySupportPkg
--  Revision:          STANDARD VERSION
--
--  Maintainer:        Jim Lewis      email:  jim@synthworks.com
--  Contributor(s):
--    Jim Lewis      email:  jim@synthworks.com
--
--  Description
--    Defines the storage policies: X, NoX, and orig
--    Supports MemoryGenericPkg
--    Policies are implemented in instances in MemoryPkg
--
--  Developed for:
--        SynthWorks Design Inc.
--        VHDL Training Classes
--        11898 SW 128th Ave.  Tigard, Or  97223
--        http://www.SynthWorks.com
--
--  Revision History:
--    Date      Version    Description
--    08/2022   2022.08    Initial revision
--
--
--  This file is part of OSVVM.
--
--  Copyright (c) 2022 by SynthWorks Design Inc.
--
--  Licensed under the Apache License, Version 2.0 (the "License");
--  you may not use this file except in compliance with the License.
--  You may obtain a copy of the License at
--
--      https://www.apache.org/licenses/LICENSE-2.0
--
--  Unless required by applicable law or agreed to in writing, software
--  distributed under the License is distributed on an "AS IS" BASIS,
--  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
--  See the License for the specific language governing permissions and
--  limitations under the License.
--

library IEEE;
  use IEEE.std_logic_1164.all;
  use IEEE.numeric_std.all;
  use IEEE.numeric_std_unsigned.all;
  use IEEE.math_real.all;
  use work.AlertLogPkg.all;

-- Declare conversions between logic vectors and memory storage elements.
package MemorySupportPkg is

  subtype MemoryBaseType is integer_vector;

  -- -----------------------------------------------
  -- Memory Policy X
  --   Maintains fidelity of X and U
  --   Each integer value stores 16 bits of data and 16 bits o X and U
  --   Bit size unlimited
  --

  subtype MemoryBaseType_X is integer_vector;

  function SizeMemoryBaseType_X (Size : integer) return integer;

  function ToMemoryBaseType_X (
    Slv  : std_logic_vector;
    Size : integer
  ) return integer_vector;

  function FromMemoryBaseType_X (
    Mem  : integer_vector;
    Size : integer
  ) return std_logic_vector;

  function InitMemoryBaseType_X (Size : integer) return integer_vector;

  -- -----------------------------------------------
  -- Memory Policy NoX
  --   X and U are stored as a 0
  --   Each integer value stores 32 bits of data
  --   Bit size unlimited
  --   For larger word widths, uses half storage as X
  --

  subtype MemoryBaseType_NoX is integer_vector;

  function SizeMemoryBaseType_NoX (Size : integer) return integer;

  function ToMemoryBaseType_NoX (
    Slv  : std_logic_vector;
    Size : integer
  ) return integer_vector;

  function FromMemoryBaseType_NoX (
    Mem  : integer_vector;
    Size : integer
  ) return std_logic_vector;

  function InitMemoryBaseType_NoX (Size : integer) return integer_vector;

  -- -----------------------------------------------
  -- Memory policy orig
  --   For backward compatibility only
  --   upto 31 bits of data
  --   X or U in any bit and the word becomes X
  --

  subtype MemoryBaseType_orig is integer_vector;

  function SizeMemoryBaseType_orig (Size : integer) return integer;

  function ToMemoryBaseType_orig (
    Slv  : std_logic_vector;
    Size : integer
  ) return integer_vector;

  function FromMemoryBaseType_orig (
    Mem  : integer_vector;
    Size : integer
  ) return std_logic_vector;

  function InitMemoryBaseType_orig (Size : integer) return integer_vector;

end MemorySupportPkg;

-- Pack and unpack words according to the selected unknown-value policy.

package body MemorySupportPkg is

  ------------------------------------------------------------
  -- Memory Policy X
  --   Maintains fidelity of X and U
  --   Each integer value stores 16 bits of data and 16 bits o X and U
  ------------------------------------------------------------
  ------------------------------------------------------------

  function SizeMemoryBaseType_X (Size : integer) return integer is

  ------------------------------------------------------------

  begin

    return integer(Ceil(real(Size) / 16.0));

  end function SizeMemoryBaseType_X;

  ------------------------------------------------------------

  function ToMemoryBaseType_X (
    Slv : std_logic_vector;
    Size : integer
  ) return integer_vector is

    ------------------------------------------------------------
    -- Reconstruct the contiguous bit vector before selecting the requested size.
    variable normalized_slv : std_logic_vector(Size * 16 - 1 downto 0);
    variable bits16         : std_logic_vector(15 downto 0);
    variable bit_is_x       : std_logic_vector(15 downto 0);
    variable bit_val        : std_logic_vector(15 downto 0);
    variable result         : integer_vector (Size - 1 downto 0);

  begin

    normalized_slv := Resize(Slv, Size * 16);

    for mem_index in result'reverse_range loop

      bits16 := normalized_slv(16 * mem_index + 15 downto 16 * mem_index);

      for bit_index in 0 to 15 loop

        if Is_X(bits16(bit_index)) then
          bit_is_x(bit_index) := '1';
          bit_val(bit_index)  := '1' when bits16(bit_index) = 'U' else '0';
        else
          bit_is_x(bit_index) := '0';
          bit_val(bit_index)  := bits16(bit_index);
        end if;

      end loop;

      result(mem_index) := to_integer(signed(bit_is_x & bit_val));

    end loop;

    return result;

  end function ToMemoryBaseType_X;

  ------------------------------------------------------------

  function FromMemoryBaseType_X (
    Mem : integer_vector;
    Size : integer
  ) return std_logic_vector is

    ------------------------------------------------------------
    constant NUM_INTEGERS : integer := Mem'length;

    -- Index the storage words from zero regardless of the incoming array bounds.
    alias NormalizedMem : integer_vector(NUM_INTEGERS - 1 downto 0) is Mem;
    -- Reconstruct the contiguous bit vector before selecting the requested size.
    variable normalized_slv : std_logic_vector(NUM_INTEGERS * 16 - 1 downto 0);
    variable bits16         : std_logic_vector(15 downto 0);
    variable bit_is_x       : std_logic_vector(15 downto 0);
    variable bit_val        : std_logic_vector(15 downto 0);

  begin

    for mem_index in NormalizedMem'reverse_range loop

      (bit_is_x, bit_val) := std_logic_vector(to_signed(NormalizedMem(mem_index), 32));

      for bit_index in 0 to 15 loop

        if bit_is_x(bit_index) = '1' then
          bits16(bit_index) := 'U' when bit_val(bit_index) = '1' else 'X';
        else
          bits16(bit_index) := bit_val(bit_index);
        end if;

      end loop;

      normalized_slv(16 * mem_index + 15 downto 16 * mem_index) := bits16;

    end loop;

    return normalized_slv(Size - 1 downto 0);

  end function FromMemoryBaseType_X;

  ------------------------------------------------------------

  function InitMemoryBaseType_X (Size : integer) return integer_vector is

    ------------------------------------------------------------
    constant BASE_U : integer_vector(0 to Size - 1) := (others => -1);

  begin

    return BASE_U;

  end function InitMemoryBaseType_X;

  ------------------------------------------------------------
  -- Memory Policy NoX
  --   X and U are stored as a 0
  --   Each integer value stores 32 bits of data
  ------------------------------------------------------------
  ------------------------------------------------------------

  function SizeMemoryBaseType_NoX (Size : integer) return integer is

  ------------------------------------------------------------

  begin

    return integer(Ceil(real(Size) / 32.0));

  end function SizeMemoryBaseType_NoX;

  ------------------------------------------------------------

  function ToMemoryBaseType_NoX (
    Slv : std_logic_vector;
    Size : integer
  ) return integer_vector is

    ------------------------------------------------------------
    -- Reconstruct the contiguous bit vector before selecting the requested size.
    variable normalized_slv : std_logic_vector(Size * 32 - 1 downto 0);
    variable bits32         : std_logic_vector(31 downto 0);
    variable bit_val        : std_logic_vector(31 downto 0);
    variable result         : integer_vector (Size - 1 downto 0);

  begin

    normalized_slv := Resize(Slv, Size * 32);

    for mem_index in result'reverse_range loop

      bits32 := normalized_slv(32 * mem_index + 31 downto 32 * mem_index);

      for bit_index in 0 to 31 loop

        if Is_X(bits32(bit_index)) then
          bit_val(bit_index) := '0';
        else
          bit_val(bit_index) := bits32(bit_index);
        end if;

      end loop;

      result(mem_index) := to_integer(signed(bit_val));

    end loop;

    return result;

  end function ToMemoryBaseType_NoX;

  ------------------------------------------------------------

  function FromMemoryBaseType_NoX (
    Mem : integer_vector;
    Size : integer
  ) return std_logic_vector is

    ------------------------------------------------------------
    constant NUM_INTEGERS : integer := Mem'length;

    -- Index the storage words from zero regardless of the incoming array bounds.
    alias NormalizedMem : integer_vector(NUM_INTEGERS - 1 downto 0) is Mem;
    -- Reconstruct the contiguous bit vector before selecting the requested size.
    variable normalized_slv : std_logic_vector(NUM_INTEGERS * 32 - 1 downto 0);
    variable bits32         : std_logic_vector(31 downto 0);
    variable bit_val        : std_logic_vector(31 downto 0);

  begin

    for mem_index in NormalizedMem'reverse_range loop

      bits32                                                    := std_logic_vector(to_signed(NormalizedMem(mem_index), 32));
      normalized_slv(32 * mem_index + 31 downto 32 * mem_index) := bits32;

    end loop;

    return normalized_slv(Size - 1 downto 0);

  end function FromMemoryBaseType_NoX;

  ------------------------------------------------------------

  function InitMemoryBaseType_NoX (Size : integer) return integer_vector is

    ------------------------------------------------------------
    constant BASE_U : integer_vector(0 to Size - 1) := (others => 0);

  begin

    return BASE_U;

  end function InitMemoryBaseType_NoX;

  ------------------------------------------------------------
  -- Memory policy orig
  --   For backward compatibility only
  --   upto 31 bits of data
  --   X or U in any bit and the word becomes X
  ------------------------------------------------------------
  ------------------------------------------------------------

  function SizeMemoryBaseType_orig (Size : integer) return integer is

  ------------------------------------------------------------

  begin

    -- would be better as an alert, but not worth the pain since this is deprecated
    assert Size < 32 report "MemoryPkg.MemInit/NewID.  DataWidth = " & to_string(Size) & " must be < 32 " severity FAILURE;
    return 1;

  end function SizeMemoryBaseType_orig;

  ------------------------------------------------------------

  function ToMemoryBaseType_orig (
    Slv : std_logic_vector;
    Size : integer
  ) return integer_vector is

    ------------------------------------------------------------
    variable result : integer;

  begin

    if (Is_X(Slv)) then
      result := -1;
    else
      result := to_integer(Slv);
    end if;

    return (1 => result);

  end function ToMemoryBaseType_orig;

  ------------------------------------------------------------

  function FromMemoryBaseType_orig (
    Mem : integer_vector;
    Size : integer
  ) return std_logic_vector is

    ------------------------------------------------------------
    variable data : std_logic_vector(Size - 1 downto 0);

  begin

    if Mem(Mem'left) >= 0 then
      -- Get the Word from the Array
      data := to_slv(Mem(Mem'left), Size);
    elsif Mem(Mem'left) = -1 then
      -- X in Word, return all X
      data := (data'range => 'X');
    else
      -- Location Uninitialized, return all X
      data := (data'range => 'U');
    end if;

    return data;

  end function FromMemoryBaseType_orig;

  ------------------------------------------------------------

  function InitMemoryBaseType_orig (Size : integer) return integer_vector is

  ------------------------------------------------------------

  begin

    return (1 => integer'left);

  end function InitMemoryBaseType_orig;

end MemorySupportPkg;
