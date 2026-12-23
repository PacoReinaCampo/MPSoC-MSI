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
--              AMBA4 APB Bus Interface                                       --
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
  use work.peripheral_apb4_pkg.all;

-- Route APB4 transfers between the configured masters and slaves.

entity peripheral_msi_interface_apb4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN    : integer := 32;
    XLEN    : integer := 32;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
  );
  port (
    -- Common signals
    preset_n : in    std_logic;
    pclk     : in    std_logic;

    -- Master Ports; APB masters connect to these
    mst_priority : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_psel     : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_penable  : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_paddr    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
    mst_pwdata   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_prdata   : out   std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_pwrite   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_pstrb    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
    mst_pprot    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_pready   : out   std_logic_vector(MASTERS - 1 downto 0);
    mst_pslverr  : out   std_logic_vector(MASTERS - 1 downto 0);

    -- Slave Ports; APB Slaves connect to these
    slv_addr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_addr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_psel      : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_penable   : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_paddr     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_pwdata    : out   std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_prdata    : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_pwrite    : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_pstrb     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN / 8 - 1 downto 0);
    slv_pprot     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
    slv_pready    : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_pslverr   : in    std_logic_vector(SLAVES - 1 downto 0)
  );
end entity peripheral_msi_interface_apb4;

-- Connect the master and slave port arrays through the crossbar.

architecture rtl of peripheral_msi_interface_apb4 is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_msi_master_port_apb4
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN    : integer := 32;
      XLEN    : integer := 32;
      MASTERS : integer := 5;
      SLAVES  : integer := 5
    );
    port (
      -- APB4 clock, active-low reset and transfer signals.
      preset_n       : in    std_logic;
      pclk           : in    std_logic;
      mst_priority   : in    std_logic_vector(2 downto 0);
      mst_psel       : in    std_logic;
      mst_penable    : in    std_logic;
      mst_paddr      : in    std_logic_vector(PLEN - 1 downto 0);
      mst_pwdata     : in    std_logic_vector(XLEN - 1 downto 0);
      mst_prdata     : out   std_logic_vector(XLEN - 1 downto 0);
      mst_pwrite     : in    std_logic;
      mst_pstrb      : in    std_logic_vector(XLEN / 8 - 1 downto 0);
      mst_pprot      : in    std_logic_vector(2 downto 0);
      mst_pready     : out   std_logic;
      mst_pslverr    : out   std_logic;
      slv_paddr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
      slv_paddr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
      slv_psel       : out   std_logic_vector(SLAVES - 1 downto 0);
      slv_penable    : out   std_logic;
      slv_paddr      : out   std_logic_vector(PLEN - 1 downto 0);
      slv_pwdata     : out   std_logic_vector(XLEN - 1 downto 0);
      slv_prdata     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
      slv_pwrite     : out   std_logic;
      slv_pstrb      : out   std_logic_vector(XLEN / 8 - 1 downto 0);
      slv_pprot      : out   std_logic_vector(2 downto 0);
      slv_pready     : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_pslverr    : in    std_logic_vector(SLAVES - 1 downto 0);
      can_switch     : out   std_logic;
      slv_priority   : out   std_logic_vector(2 downto 0);
      master_granted : in    std_logic_vector(SLAVES - 1 downto 0)
    );
  end component peripheral_msi_master_port_apb4;

  component peripheral_msi_slave_port_apb4
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN    : integer := 32;
      XLEN    : integer := 32;
      MASTERS : integer := 5;
      SLAVES  : integer := 5
    );
    port (
      -- APB4 clock, active-low reset and transfer signals.
      preset_n       : in    std_logic;
      pclk           : in    std_logic;
      mst_priority   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_psel       : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_penable    : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_paddr      : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
      mst_pwdata     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
      mst_prdata     : out   std_logic_vector(XLEN - 1 downto 0);
      mst_pwrite     : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_pstrb      : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
      mst_pprot      : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_pready     : out   std_logic;
      mst_pslverr    : out   std_logic;
      slv_psel       : out   std_logic;
      slv_penable    : out   std_logic;
      slv_paddr      : out   std_logic_vector(PLEN - 1 downto 0);
      slv_pwdata     : out   std_logic_vector(XLEN - 1 downto 0);
      slv_prdata     : in    std_logic_vector(XLEN - 1 downto 0);
      slv_pwrite     : out   std_logic;
      slv_pstrb      : out   std_logic_vector(XLEN / 8 - 1 downto 0);
      slv_pprot      : out   std_logic_vector(2 downto 0);
      slv_pready     : in    std_logic;
      slv_pslverr    : in    std_logic;
      can_switch     : in    std_logic_vector(MASTERS - 1 downto 0);
      granted_master : out   std_logic_vector(MASTERS - 1 downto 0)
    );
  end component peripheral_msi_slave_port_apb4;

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Collect signals from the master ports.
  signal from_mst_priority   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_psel       : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal from_mst_penable    : std_logic_vector(MASTERS - 1 downto 0);
  signal from_mst_paddr      : std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal from_mst_pwdata     : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
  signal to_mst_prdata       : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
  signal from_mst_pwrite     : std_logic_vector(MASTERS - 1 downto 0);
  signal from_mst_pstrb      : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
  signal from_mst_pprot      : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_can_switch : std_logic_vector(MASTERS - 1 downto 0);
  signal to_mst_pready       : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal to_mst_pslverr      : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal to_mst_grant        : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);

  -- Route signals to the slave ports.
  signal to_slv_priority   : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_psel       : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_penable    : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_paddr      : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal to_slv_pwdata     : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
  signal from_slv_prdata   : std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
  signal to_slv_pwrite     : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_pstrb      : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
  signal to_slv_pprot      : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_can_switch : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal from_slv_pready   : std_logic_vector(SLAVES - 1 downto 0);
  signal from_slv_pslverr  : std_logic_vector(SLAVES - 1 downto 0);
  signal from_slv_grant    : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Hookup Master Interfaces

  gen_master_ports : for master_index in 0 to MASTERS - 1 generate
    -- Decode one master request stream.
    u_master_port : peripheral_msi_master_port_apb4
      generic map (
        PLEN    => PLEN,
        XLEN    => XLEN,
        MASTERS => MASTERS,
        SLAVES  => SLAVES
      )
      port map (
        preset_n       => preset_n,
        pclk           => pclk,
        mst_priority   => mst_priority(master_index),
        mst_psel       => mst_psel(master_index),
        mst_penable    => mst_penable(master_index),
        mst_paddr      => mst_paddr(master_index),
        mst_pwdata     => mst_pwdata(master_index),
        mst_prdata     => mst_prdata(master_index),
        mst_pwrite     => mst_pwrite(master_index),
        mst_pstrb      => mst_pstrb(master_index),
        mst_pprot      => mst_pprot(master_index),
        mst_pready     => mst_pready(master_index),
        mst_pslverr    => mst_pslverr(master_index),
        slv_paddr_mask => slv_addr_mask,
        slv_paddr_base => slv_addr_base,
        slv_priority   => from_mst_priority(master_index),
        slv_psel       => from_mst_psel(master_index),
        slv_penable    => from_mst_penable(master_index),
        slv_paddr      => from_mst_paddr(master_index),
        slv_pwdata     => from_mst_pwdata(master_index),
        slv_prdata     => to_mst_prdata(master_index),
        slv_pwrite     => from_mst_pwrite(master_index),
        slv_pstrb      => from_mst_pstrb(master_index),
        slv_pprot      => from_mst_pprot(master_index),
        slv_pready     => to_mst_pready(master_index),
        slv_pslverr    => to_mst_pslverr(master_index),
        can_switch     => from_mst_can_switch(master_index),
        master_granted => to_mst_grant(master_index)
      );

  end generate gen_master_ports;

  -- Crossbar wire mangling: Master --> Slave

  gen_slave_requests : for slave_index in 0 to SLAVES - 1 generate
    -- Collect the request from each master for this target.

    gen_request_sources : for master_index in 0 to MASTERS - 1 generate
      to_slv_priority(slave_index)(master_index)   <= from_mst_priority(master_index);
      to_slv_psel(slave_index)(master_index)       <= from_mst_psel(master_index)(slave_index);
      to_slv_penable(slave_index)(master_index)    <= from_mst_penable(master_index);
      to_slv_paddr(slave_index)(master_index)      <= from_mst_paddr(master_index);
      to_slv_pwdata(slave_index)(master_index)     <= from_mst_pwdata(master_index);
      to_slv_pwrite(slave_index)(master_index)     <= from_mst_pwrite(master_index);
      to_slv_pstrb(slave_index)(master_index)      <= from_mst_pstrb(master_index);
      to_slv_pprot(slave_index)(master_index)      <= from_mst_pprot(master_index);
      to_slv_can_switch(slave_index)(master_index) <= from_mst_can_switch(master_index);
    end generate gen_request_sources;

  end generate gen_slave_requests;

  -- Crossbar wire mangling: Slave --> Master

  gen_master_responses : for master_index in 0 to MASTERS - 1 generate
    -- Route each target response back to this master.

    gen_response_sources : for slave_index in 0 to SLAVES - 1 generate
      to_mst_grant(master_index)(slave_index)   <= from_slv_grant(slave_index)(master_index);
      to_mst_prdata(master_index)(slave_index)  <= from_slv_prdata(slave_index);
      to_mst_pready(master_index)(slave_index)  <= from_slv_pready(slave_index);
      to_mst_pslverr(master_index)(slave_index) <= from_slv_pslverr(slave_index);
    end generate gen_response_sources;

  end generate gen_master_responses;

  -- Hookup Slave Interfaces

  gen_slave_ports : for slave_index in 0 to SLAVES - 1 generate
    -- Arbitrate requests for one target.
    u_slave_port : peripheral_msi_slave_port_apb4
      generic map (
        PLEN    => PLEN,
        XLEN    => XLEN,
        MASTERS => MASTERS,
        SLAVES  => SLAVES
      )
      port map (
        preset_n       => preset_n,
        pclk           => pclk,
        mst_priority   => to_slv_priority(slave_index),
        mst_psel       => to_slv_psel(slave_index),
        mst_penable    => to_slv_penable(slave_index),
        mst_paddr      => to_slv_paddr(slave_index),
        mst_pwdata     => to_slv_pwdata(slave_index),
        mst_prdata     => from_slv_prdata(slave_index),
        mst_pwrite     => to_slv_pwrite(slave_index),
        mst_pstrb      => to_slv_pstrb(slave_index),
        mst_pprot      => to_slv_pprot(slave_index),
        mst_pready     => from_slv_pready(slave_index),
        mst_pslverr    => from_slv_pslverr(slave_index),
        slv_psel       => slv_psel(slave_index),
        slv_penable    => slv_penable(slave_index),
        slv_paddr      => slv_paddr(slave_index),
        slv_pwdata     => slv_pwdata(slave_index),
        slv_prdata     => slv_prdata(slave_index),
        slv_pwrite     => slv_pwrite(slave_index),
        slv_pstrb      => slv_pstrb(slave_index),
        slv_pprot      => slv_pprot(slave_index),
        slv_pready     => slv_pready(slave_index),
        slv_pslverr    => slv_pslverr(slave_index),
        can_switch     => to_slv_can_switch(slave_index),
        granted_master => from_slv_grant(slave_index)
      );

  end generate gen_slave_ports;

end architecture rtl;
