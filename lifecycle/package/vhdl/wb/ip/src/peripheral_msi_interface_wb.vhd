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
--              Master Slave Interface                                        --
--              WishBone Bus Interface                                        --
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
  use work.peripheral_wb_pkg.all;

-- Route Wishbone transfers between the configured masters and slaves.

entity peripheral_msi_interface_wb is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN    : integer := 32;
    XLEN    : integer := 32;
    MASTERS : integer := 5; -- number of WB masters
    SLAVES  : integer := 5  -- number of WB slaves
  );
  port (
    -- Common signals
    wb_rst_i : in    std_logic;
    wb_clk_i : in    std_logic;

    -- Master Ports (connect to WB Masters)
    mst_priority : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_adr_i    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
    mst_dat_i    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_dat_o    : out   std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_sel_i    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
    mst_we_i     : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_cyc_i    : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_stb_i    : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_cti_i    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_bte_i    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
    mst_ack_o    : out   std_logic_vector(MASTERS - 1 downto 0);
    mst_err_o    : out   std_logic_vector(MASTERS - 1 downto 0);
    mst_rty_o    : out   std_logic_vector(MASTERS - 1 downto 0);

    -- Slave Ports (connect to WB Slaves)
    slv_addr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_addr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_adr_o     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_dat_o     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_dat_i     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_sel_o     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN / 8 - 1 downto 0);
    slv_we_o      : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_cyc_o     : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_stb_o     : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_cti_o     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
    slv_bte_o     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
    slv_ack_i     : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_err_i     : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_rty_i     : in    std_logic_vector(SLAVES - 1 downto 0)
  );
end entity peripheral_msi_interface_wb;

-- Connect the master and slave port arrays through the crossbar.

architecture rtl of peripheral_msi_interface_wb is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_msi_master_port_wb
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN    : integer := 32;
      XLEN    : integer := 32;
      MASTERS : integer := 5;
      SLAVES  : integer := 5
    );
    port (
      -- Wishbone clock, reset and transfer signals.
      wb_rst_i       : in    std_logic;
      wb_clk_i       : in    std_logic;
      mst_priority   : in    std_logic_vector(2 downto 0);
      mst_adr_i      : in    std_logic_vector(PLEN - 1 downto 0);
      mst_dat_i      : in    std_logic_vector(XLEN - 1 downto 0);
      mst_dat_o      : out   std_logic_vector(XLEN - 1 downto 0);
      mst_sel_i      : in    std_logic_vector(XLEN / 8 - 1 downto 0);
      mst_we_i       : in    std_logic;
      mst_cyc_i      : in    std_logic;
      mst_stb_i      : in    std_logic;
      mst_cti_i      : in    std_logic_vector(2 downto 0);
      mst_bte_i      : in    std_logic_vector(1 downto 0);
      mst_ack_o      : out   std_logic;
      mst_err_o      : out   std_logic;
      mst_rty_o      : out   std_logic;
      slv_addr_mask  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
      slv_addr_base  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
      slv_cyc        : out   std_logic_vector(SLAVES - 1 downto 0);
      slv_stb        : out   std_logic;
      slv_adr        : out   std_logic_vector(PLEN - 1 downto 0);
      slv_dat_o      : out   std_logic_vector(XLEN - 1 downto 0);
      slv_dat_i      : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
      slv_sel        : out   std_logic_vector(XLEN / 8 - 1 downto 0);
      slv_we         : out   std_logic;
      slv_cti        : out   std_logic_vector(2 downto 0);
      slv_bte        : out   std_logic_vector(1 downto 0);
      slv_ack        : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_err        : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_rty        : in    std_logic_vector(SLAVES - 1 downto 0);
      can_switch     : out   std_logic;
      slv_priority   : out   std_logic_vector(2 downto 0);
      master_granted : in    std_logic_vector(SLAVES - 1 downto 0)
    );
  end component peripheral_msi_master_port_wb;

  component peripheral_msi_slave_port_wb
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN    : integer := 32;
      XLEN    : integer := 32;
      MASTERS : integer := 5;
      SLAVES  : integer := 5
    );
    port (
      -- Wishbone clock, reset and transfer signals.
      wb_rst_i       : in    std_logic;
      wb_clk_i       : in    std_logic;
      mst_priority   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_cyc        : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_stb        : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_adr        : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
      mst_dat_i      : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
      mst_dat_o      : out   std_logic_vector(XLEN - 1 downto 0);
      mst_sel        : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
      mst_we         : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_cti        : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_bte        : in    std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
      mst_ack        : out   std_logic;
      mst_err        : out   std_logic;
      mst_rty        : out   std_logic;
      slv_adr_o      : out   std_logic_vector(PLEN - 1 downto 0);
      slv_dat_o      : out   std_logic_vector(XLEN - 1 downto 0);
      slv_dat_i      : in    std_logic_vector(XLEN - 1 downto 0);
      slv_sel_o      : out   std_logic_vector(XLEN / 8 - 1 downto 0);
      slv_we_o       : out   std_logic;
      slv_cyc_o      : out   std_logic;
      slv_stb_o      : out   std_logic;
      slv_cti_o      : out   std_logic_vector(2 downto 0);
      slv_bte_o      : out   std_logic_vector(1 downto 0);
      slv_ack_i      : in    std_logic;
      slv_err_i      : in    std_logic;
      slv_rty_i      : in    std_logic;
      can_switch     : in    std_logic_vector(MASTERS - 1 downto 0);
      granted_master : out   std_logic_vector(MASTERS - 1 downto 0)
    );
  end component peripheral_msi_slave_port_wb;

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- From Master Port
  signal from_mst_priority   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_cyc        : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal from_mst_stb        : std_logic_vector(MASTERS - 1 downto 0);
  signal from_mst_adr        : std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal from_mst_dat        : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
  signal from_mst_sel        : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
  signal from_mst_we         : std_logic_vector(MASTERS - 1 downto 0);
  signal from_mst_cti        : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_bte        : std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
  signal from_mst_can_switch : std_logic_vector(MASTERS - 1 downto 0);

  -- To Master Port
  signal to_mst_master_granted : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);

  -- From Slave Port
  signal from_slv_dat            : std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
  signal from_slv_ack            : std_logic_vector(SLAVES - 1 downto 0);
  signal from_slv_err            : std_logic_vector(SLAVES - 1 downto 0);
  signal from_slv_rty            : std_logic_vector(SLAVES - 1 downto 0);
  signal from_slv_granted_master : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);

  -- To Slave Port
  signal to_slv_cyc : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Hookup Master Ports

  gen_master_ports : for master_index in 0 to MASTERS - 1 generate
    -- Decode one master request stream.
    u_master_port : peripheral_msi_master_port_wb
      generic map (
        PLEN    => PLEN,
        XLEN    => XLEN,
        MASTERS => MASTERS,
        SLAVES  => SLAVES
      )
      port map (
        wb_rst_i       => wb_rst_i,
        wb_clk_i       => wb_clk_i,
        mst_priority   => mst_priority(master_index),
        mst_adr_i      => mst_adr_i(master_index),
        mst_dat_i      => mst_dat_i(master_index),
        mst_dat_o      => mst_dat_o(master_index),
        mst_sel_i      => mst_sel_i(master_index),
        mst_we_i       => mst_we_i(master_index),
        mst_cyc_i      => mst_cyc_i(master_index),
        mst_stb_i      => mst_stb_i(master_index),
        mst_cti_i      => mst_cti_i(master_index),
        mst_bte_i      => mst_bte_i(master_index),
        mst_ack_o      => mst_ack_o(master_index),
        mst_err_o      => mst_err_o(master_index),
        mst_rty_o      => mst_rty_o(master_index),
        slv_addr_mask  => slv_addr_mask,
        slv_addr_base  => slv_addr_base,
        slv_cyc        => from_mst_cyc(master_index),
        slv_stb        => from_mst_stb(master_index),
        slv_adr        => from_mst_adr(master_index),
        slv_dat_o      => from_mst_dat(master_index),
        slv_dat_i      => from_slv_dat,
        slv_sel        => from_mst_sel(master_index),
        slv_we         => from_mst_we(master_index),
        slv_cti        => from_mst_cti(master_index),
        slv_bte        => from_mst_bte(master_index),
        slv_ack        => from_slv_ack,
        slv_err        => from_slv_err,
        slv_rty        => from_slv_rty,
        can_switch     => from_mst_can_switch(master_index),
        slv_priority   => from_mst_priority(master_index),
        master_granted => to_mst_master_granted(master_index)
      );

    -- Distribute the grant indications by master.

    gen_master_granted : for slave_index in 0 to SLAVES - 1 generate
      to_mst_master_granted(master_index)(slave_index) <= from_slv_granted_master(slave_index)(master_index);
    end generate gen_master_granted;

  end generate gen_master_ports;

  -- Hookup Slave Ports

  gen_slave_ports : for slave_index in 0 to SLAVES - 1 generate
    -- Route the cycle control to each slave.

    gen_slv_cyc : for master_index in 0 to MASTERS - 1 generate
      to_slv_cyc(slave_index)(master_index) <= from_mst_cyc(master_index)(slave_index);
    end generate gen_slv_cyc;

    -- Arbitrate requests for one target.
    u_slave_port : peripheral_msi_slave_port_wb
      generic map (
        PLEN    => PLEN,
        XLEN    => XLEN,
        MASTERS => MASTERS,
        SLAVES  => SLAVES
      )
      port map (
        wb_rst_i       => wb_rst_i,
        wb_clk_i       => wb_clk_i,
        mst_priority   => from_mst_priority,
        mst_cyc        => to_slv_cyc(slave_index),
        mst_stb        => from_mst_stb,
        mst_adr        => from_mst_adr,
        mst_dat_i      => from_mst_dat,
        mst_dat_o      => from_slv_dat(slave_index),
        mst_sel        => from_mst_sel,
        mst_we         => from_mst_we,
        mst_cti        => from_mst_cti,
        mst_bte        => from_mst_bte,
        mst_ack        => from_slv_ack(slave_index),
        mst_err        => from_slv_err(slave_index),
        mst_rty        => from_slv_rty(slave_index),
        slv_adr_o      => slv_adr_o(slave_index),
        slv_dat_o      => slv_dat_o(slave_index),
        slv_dat_i      => slv_dat_i(slave_index),
        slv_sel_o      => slv_sel_o(slave_index),
        slv_we_o       => slv_we_o(slave_index),
        slv_cyc_o      => slv_cyc_o(slave_index),
        slv_stb_o      => slv_stb_o(slave_index),
        slv_cti_o      => slv_cti_o(slave_index),
        slv_bte_o      => slv_bte_o(slave_index),
        slv_ack_i      => slv_ack_i(slave_index),
        slv_err_i      => slv_err_i(slave_index),
        slv_rty_i      => slv_rty_i(slave_index),
        can_switch     => from_mst_can_switch,
        granted_master => from_slv_granted_master(slave_index)
      );

  end generate gen_slave_ports;

end architecture rtl;
