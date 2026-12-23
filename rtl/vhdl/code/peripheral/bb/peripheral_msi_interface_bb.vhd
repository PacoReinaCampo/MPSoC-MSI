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
--              MPSoC-RISCV CPU                                               --
--              Master Slave Interface Top                                    --
--              BackBone Bus Interface                                        --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2018-2019 by the author(s)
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
  use work.vhdl_pkg.all;
  use work.peripheral_bb_pkg.all;

-- Route BB transfers between the configured masters and slaves.

entity peripheral_msi_interface_bb is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN    : integer := 14;
    XLEN    : integer := 16;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
  );
  port (
    -- Common signals
    puc_rst : in    std_logic;
    mclk    : in    std_logic;

    -- Master Ports; BackBone Bus initiators connect to these
    mst_priority : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_per_addr : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
    mst_per_en   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_per_we   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
    mst_per_din  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_per_dout : out   std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);

    -- Slave Ports; BackBone Bus targets connect to these
    slv_addr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_addr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_per_addr  : out   std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_per_en    : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_per_we    : out   std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN / 8 - 1 downto 0);
    slv_per_din   : out   std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_per_dout  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0)
  );
end entity peripheral_msi_interface_bb;

-- Connect the master and slave port arrays through the crossbar.

architecture rtl of peripheral_msi_interface_bb is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_msi_master_port_bb
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN    : integer := 14;
      XLEN    : integer := 16;
      MASTERS : integer := 5;
      SLAVES  : integer := 5
    );
    port (
      -- BB clock, reset and transfer signals.
      puc_rst        : in    std_logic;
      mclk           : in    std_logic;
      mst_priority   : in    std_logic_vector(2 downto 0);
      mst_per_addr   : in    std_logic_vector(PLEN - 1 downto 0);
      mst_per_en     : in    std_logic;
      mst_per_we     : in    std_logic_vector(XLEN / 8 - 1 downto 0);
      mst_per_din    : in    std_logic_vector(XLEN - 1 downto 0);
      mst_per_dout   : out   std_logic_vector(XLEN - 1 downto 0);
      slv_addr_mask  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
      slv_addr_base  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
      slv_priority   : out   std_logic_vector(2 downto 0);
      slv_per_en     : out   std_logic_vector(SLAVES - 1 downto 0);
      slv_per_addr   : out   std_logic_vector(PLEN - 1 downto 0);
      slv_per_we     : out   std_logic_vector(XLEN / 8 - 1 downto 0);
      slv_per_din    : out   std_logic_vector(XLEN - 1 downto 0);
      slv_per_dout   : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
      can_switch     : out   std_logic;
      master_granted : in    std_logic_vector(SLAVES - 1 downto 0)
    );
  end component peripheral_msi_master_port_bb;

  component peripheral_msi_slave_port_bb
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN    : integer := 14;
      XLEN    : integer := 16;
      MASTERS : integer := 5;
      SLAVES  : integer := 5
    );
    port (
      -- BB clock, reset and transfer signals.
      puc_rst        : in    std_logic;
      mclk           : in    std_logic;
      mst_priority   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_per_en     : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_per_addr   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
      mst_per_we     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
      mst_per_din    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
      mst_per_dout   : out   std_logic_vector(XLEN - 1 downto 0);
      slv_per_en     : out   std_logic;
      slv_per_addr   : out   std_logic_vector(PLEN - 1 downto 0);
      slv_per_we     : out   std_logic_vector(XLEN / 8 - 1 downto 0);
      slv_per_din    : out   std_logic_vector(XLEN - 1 downto 0);
      slv_per_dout   : in    std_logic_vector(XLEN - 1 downto 0);
      can_switch     : in    std_logic_vector(MASTERS - 1 downto 0);
      granted_master : out   std_logic_vector(MASTERS - 1 downto 0)
    );
  end component peripheral_msi_slave_port_bb;

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Collect signals from the master ports.
  signal from_mst_priority   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_en         : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal from_mst_addr       : std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal from_mst_we         : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
  signal from_mst_din        : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
  signal to_mst_dout         : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
  signal from_mst_can_switch : std_logic_vector(MASTERS - 1 downto 0);
  signal to_mst_grant        : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);

  -- Route signals to the slave ports.
  signal to_slv_priority   : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_en         : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_addr       : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal to_slv_we         : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
  signal to_slv_din        : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
  signal from_slv_dout     : std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
  signal to_slv_can_switch : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal from_slv_grant    : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Provide a request path for every master.

  gen_master_ports : for master_index in 0 to MASTERS - 1 generate
    -- Decode one master request stream.
    u_master_port : peripheral_msi_master_port_bb
      generic map (
        PLEN    => PLEN,
        XLEN    => XLEN,
        MASTERS => MASTERS,
        SLAVES  => SLAVES
      )
      port map (
        puc_rst        => puc_rst,
        mclk           => mclk,
        mst_priority   => mst_priority(master_index),
        mst_per_addr   => mst_per_addr(master_index),
        mst_per_en     => mst_per_en(master_index),
        mst_per_we     => mst_per_we(master_index),
        mst_per_din    => mst_per_din(master_index),
        mst_per_dout   => mst_per_dout(master_index),
        slv_addr_mask  => slv_addr_mask,
        slv_addr_base  => slv_addr_base,
        slv_priority   => from_mst_priority(master_index),
        slv_per_en     => from_mst_en(master_index),
        slv_per_addr   => from_mst_addr(master_index),
        slv_per_we     => from_mst_we(master_index),
        slv_per_din    => from_mst_din(master_index),
        slv_per_dout   => to_mst_dout(master_index),
        can_switch     => from_mst_can_switch(master_index),
        master_granted => to_mst_grant(master_index)
      );

  end generate gen_master_ports;

  -- Crossbar wire mangling: Master --> Slave

  gen_slave_requests : for slave_index in 0 to SLAVES - 1 generate
    -- Collect the request from each master for this target.

    gen_request_sources : for master_index in 0 to MASTERS - 1 generate
      to_slv_priority(slave_index)(master_index)   <= from_mst_priority(master_index);
      to_slv_en(slave_index)(master_index)         <= from_mst_en(master_index)(slave_index);
      to_slv_addr(slave_index)(master_index)       <= from_mst_addr(master_index);
      to_slv_we(slave_index)(master_index)         <= from_mst_we(master_index);
      to_slv_din(slave_index)(master_index)        <= from_mst_din(master_index);
      to_slv_can_switch(slave_index)(master_index) <= from_mst_can_switch(master_index);
    end generate gen_request_sources;

  end generate gen_slave_requests;

  -- Crossbar wire mangling: Slave --> Master

  gen_master_responses : for master_index in 0 to MASTERS - 1 generate
    -- Route each target response back to this master.

    gen_response_sources : for slave_index in 0 to SLAVES - 1 generate
      to_mst_grant(master_index)(slave_index) <= from_slv_grant(slave_index)(master_index);
      to_mst_dout(master_index)(slave_index)  <= from_slv_dout(slave_index);
    end generate gen_response_sources;

  end generate gen_master_responses;

  -- Provide an arbitration path for every slave.

  gen_slave_ports : for slave_index in 0 to SLAVES - 1 generate
    -- Arbitrate requests for one target.
    u_slave_port : peripheral_msi_slave_port_bb
      generic map (
        PLEN    => PLEN,
        XLEN    => XLEN,
        MASTERS => MASTERS,
        SLAVES  => SLAVES
      )
      port map (
        puc_rst        => puc_rst,
        mclk           => mclk,
        mst_priority   => to_slv_priority(slave_index),
        mst_per_en     => to_slv_en(slave_index),
        mst_per_addr   => to_slv_addr(slave_index),
        mst_per_we     => to_slv_we(slave_index),
        mst_per_din    => to_slv_din(slave_index),
        mst_per_dout   => from_slv_dout(slave_index),
        slv_per_en     => slv_per_en(slave_index),
        slv_per_addr   => slv_per_addr(slave_index),
        slv_per_we     => slv_per_we(slave_index),
        slv_per_din    => slv_per_din(slave_index),
        slv_per_dout   => slv_per_dout(slave_index),
        can_switch     => to_slv_can_switch(slave_index),
        granted_master => from_slv_grant(slave_index)
      );

  end generate gen_slave_ports;

end architecture rtl;
