--------------------------------------------------------------------------------
--                                            __ _      _     _               --
--                                           / _(_)    | |   | |              --
--                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              --
--               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              --
--              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              --
--               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              --
--                  | |                                                       --
--                  |_|                                                       --
--                                                                            --
--                                                                            --
--              Package                                                       --
--              Bus Functional Model                                          --
--              AMBA4 AHB-Lite Bus Interface                                  --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2017-2018 by the author(s)
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
-- THE SOFTWARE.
--
--------------------------------------------------------------------------------
-- Author(s):
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use ieee.math_real.all;

-- Provide multidimensional logic arrays and vector reduction helpers.
package vhdl_pkg is

  ------------------------------------------------------------------------------
  -- Types
  ------------------------------------------------------------------------------
  -- Select a std_logic_vector element using one index.

  type std_logic_matrix_t is array (natural range <>) of std_logic_vector;

  -- Select a std_logic_matrix_t element using one index.

  type std_logic_3array_t is array (natural range <>) of std_logic_matrix_t;

  -- Select a std_logic_3array_t element using one index.

  type std_logic_4array_t is array (natural range <>) of std_logic_3array_t;

  -- Select a std_logic_4array_t element using one index.

  type std_logic_5array_t is array (natural range <>) of std_logic_4array_t;

  -- Select a std_logic_5array_t element using one index.

  type std_logic_6array_t is array (natural range <>) of std_logic_5array_t;

  -- Select a std_logic_6array_t element using one index.

  type std_logic_7array_t is array (natural range <>) of std_logic_6array_t;

  -- Select a std_logic_7array_t element using one index.

  type std_logic_8array_t is array (natural range <>) of std_logic_7array_t;

  -- Select a std_logic_8array_t element using one index.

  type std_logic_9array_t is array (natural range <>) of std_logic_8array_t;

  -- Select a std_logic element using two indices.

  type xy_std_logic_t is array (natural range <>, natural range <>) of std_logic;

  -- Select a std_logic_vector element using two indices.

  type xy_std_logic_vector_t is array (natural range <>, natural range <>) of std_logic_vector;

  -- Select a std_logic_matrix_t element using two indices.

  type xy_std_logic_matrix_t is array (natural range <>, natural range <>) of std_logic_matrix_t;

  -- Select a std_logic_3array_t element using two indices.

  type xy_std_logic_3array_t is array (natural range <>, natural range <>) of std_logic_3array_t;

  -- Select a std_logic_4array_t element using two indices.

  type xy_std_logic_4array_t is array (natural range <>, natural range <>) of std_logic_4array_t;

  -- Select a std_logic_5array_t element using two indices.

  type xy_std_logic_5array_t is array (natural range <>, natural range <>) of std_logic_5array_t;

  -- Select a std_logic_6array_t element using two indices.

  type xy_std_logic_6array_t is array (natural range <>, natural range <>) of std_logic_6array_t;

  -- Select a std_logic_7array_t element using two indices.

  type xy_std_logic_7array_t is array (natural range <>, natural range <>) of std_logic_7array_t;

  -- Select a std_logic_8array_t element using two indices.

  type xy_std_logic_8array_t is array (natural range <>, natural range <>) of std_logic_8array_t;

  -- Select a std_logic_9array_t element using two indices.

  type xy_std_logic_9array_t is array (natural range <>, natural range <>) of std_logic_9array_t;

  -- Select a std_logic element using three indices.

  type xyz_std_logic_t is array (natural range <>, natural range <>, natural range <>) of std_logic;

  -- Select a std_logic_vector element using three indices.

  type xyz_std_logic_vector_t is array (natural range <>, natural range <>, natural range <>) of std_logic_vector;

  -- Select a std_logic_matrix_t element using three indices.

  type xyz_std_logic_matrix_t is array (natural range <>, natural range <>, natural range <>) of std_logic_matrix_t;

  -- Select a std_logic_3array_t element using three indices.

  type xyz_std_logic_3array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_3array_t;

  -- Select a std_logic_4array_t element using three indices.

  type xyz_std_logic_4array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_4array_t;

  -- Select a std_logic_5array_t element using three indices.

  type xyz_std_logic_5array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_5array_t;

  -- Select a std_logic_6array_t element using three indices.

  type xyz_std_logic_6array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_6array_t;

  -- Select a std_logic_7array_t element using three indices.

  type xyz_std_logic_7array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_7array_t;

  -- Select a std_logic_8array_t element using three indices.

  type xyz_std_logic_8array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_8array_t;

  -- Select a std_logic_9array_t element using three indices.

  type xyz_std_logic_9array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_9array_t;

  -- Convert a Boolean condition to a logic bit.

  function to_stdlogic (
    -- Boolean condition to convert.
    input          : boolean
  ) return std_logic;
  -- Determine the index width for the configured port count.

  function sel_bits (
    -- Number of selectable entries.
    n                 : integer
  ) return integer;
  -- Reduce the input vector with the AND operation.

  function reduce_and (
    -- Input bits to combine.
    reduce_and_in   : std_logic_vector
  ) return std_logic;
  -- Reduce the input vector with the NAND operation.

  function reduce_nand (
    -- Input bits to combine.
    reduce_nand_in : std_logic_vector
  ) return std_logic;
  -- Reduce the input vector with the NOR operation.

  function reduce_nor (
    -- Input bits to combine.
    reduce_nor_in   : std_logic_vector
  ) return std_logic;
  -- Reduce the input vector with the OR operation.

  function reduce_or (
    -- Input bits to combine.
    reduce_or_in     : std_logic_vector
  ) return std_logic;
  -- Reduce the input vector with the XOR operation.

  function reduce_xor (
    -- Input bits to combine.
    reduce_xor_in   : std_logic_vector
  ) return std_logic;

end package vhdl_pkg;

-- Implement the shared selection and logic reduction functions.

package body vhdl_pkg is

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------
  -- Convert a Boolean condition to a logic bit.

  function to_stdlogic (
    -- Boolean condition to convert.
    input : boolean
  ) return std_logic is
  begin

    if input then
      return('1');
    else
      return('0');
    end if;

  end function to_stdlogic;

  -- Determine the index width for the configured port count.

  function sel_bits (
    -- Number of selectable entries.
    n : integer
  ) return integer is
  begin

    if n > 1 then
      return integer(ceil(log2(real(n))));
    else
      return 1;
    end if;

  end function sel_bits;

  -- Reduce the input vector with the AND operation.

  function reduce_and (
    -- Input bits to combine.
    reduce_and_in : std_logic_vector
  ) return std_logic is

    -- Accumulate the AND reduction across the input bits.
    variable reduce_and_out : std_logic := '1';

  begin

    for i in reduce_and_in'range loop

      reduce_and_out := reduce_and_out and reduce_and_in(i);

    end loop;

    return reduce_and_out;

  end function reduce_and;

  -- Reduce the input vector with the NAND operation.

  function reduce_nand (
    -- Input bits to combine.
    reduce_nand_in : std_logic_vector
  ) return std_logic is
  begin

    return not reduce_and(reduce_nand_in);

  end function reduce_nand;

  -- Reduce the input vector with the NOR operation.

  function reduce_nor (
    -- Input bits to combine.
    reduce_nor_in : std_logic_vector
  ) return std_logic is
  begin

    return not reduce_or(reduce_nor_in);

  end function reduce_nor;

  -- Reduce the input vector with the OR operation.

  function reduce_or (
    -- Input bits to combine.
    reduce_or_in : std_logic_vector
  ) return std_logic is

    -- Accumulate the OR reduction across the input bits.
    variable reduce_or_out : std_logic := '0';

  begin

    for i in reduce_or_in'range loop

      reduce_or_out := reduce_or_out or reduce_or_in(i);

    end loop;

    return reduce_or_out;

  end function reduce_or;

  -- Reduce the input vector with the XOR operation.

  function reduce_xor (
    -- Input bits to combine.
    reduce_xor_in : std_logic_vector
  ) return std_logic is

    -- Accumulate the XOR reduction across the input bits.
    variable reduce_xor_out : std_logic := '0';

  begin

    for i in reduce_xor_in'range loop

      reduce_xor_out := reduce_xor_out xor reduce_xor_in(i);

    end loop;

    return reduce_xor_out;

  end function reduce_xor;

end package body vhdl_pkg;
