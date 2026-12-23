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
--              AMBA4 AHB-Lite Bus Interface                                  --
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
  use work.peripheral_ahb4_pkg.all;

-- Route AHB4 transfers between the configured masters and slaves.

entity peripheral_msi_interface_ahb4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN    : integer := 64;
    XLEN    : integer := 64;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
  );
  port (
    -- Common signals
    hreset_n : in    std_logic;
    hclk     : in    std_logic;

    -- Master Ports; AHB masters connect to these
    -- thus these are actually AHB Slave Interfaces
    mst_priority : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);

    -- AHB4 transfer control and response signals.
    mst_hsel      : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_haddr     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
    mst_hwdata    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_hrdata    : out   std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_hwrite    : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_hsize     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_hburst    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_hprot     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_htrans    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
    mst_hmastlock : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_hreadyout : out   std_logic_vector(MASTERS - 1 downto 0);
    mst_hready    : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_hresp     : out   std_logic_vector(MASTERS - 1 downto 0);

    -- Slave Ports; AHB Slaves connect to these
    --  thus these are actually AHB Master Interfaces
    slv_addr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_addr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);

    -- AHB4 transfer control and response signals.
    slv_hsel      : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_haddr     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_hwdata    : out   std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_hrdata    : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_hwrite    : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_hsize     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
    slv_hburst    : out   std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
    slv_hprot     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
    slv_htrans    : out   std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
    slv_hmastlock : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_hreadyout : out   std_logic_vector(SLAVES - 1 downto 0); -- HREADYOUT to slave-decoder; generates HREADY to all connected slaves
    slv_hready    : in    std_logic_vector(SLAVES - 1 downto 0); -- combinatorial HREADY from all connected slaves
    slv_hresp     : in    std_logic_vector(SLAVES - 1 downto 0)
  );
end entity peripheral_msi_interface_ahb4;

-- Connect the master and slave port arrays through the crossbar.

architecture rtl of peripheral_msi_interface_ahb4 is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_msi_master_port_ahb4
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN    : integer := 64;
      XLEN    : integer := 64;
      MASTERS : integer := 5;
      SLAVES  : integer := 5
    );
    port (
      -- Common signals
      hclk     : in    std_logic;
      hreset_n : in    std_logic;

      -- AHB Slave Interfaces (receive data from AHB Masters)
      -- AHB Masters connect to these ports
      mst_priority : in    std_logic_vector(2 downto 0);

      -- AHB4 transfer control and response signals.
      mst_hsel      : in    std_logic;
      mst_haddr     : in    std_logic_vector(PLEN - 1 downto 0);
      mst_hwdata    : in    std_logic_vector(XLEN - 1 downto 0);
      mst_hrdata    : out   std_logic_vector(XLEN - 1 downto 0);
      mst_hwrite    : in    std_logic;
      mst_hsize     : in    std_logic_vector(2 downto 0);
      mst_hburst    : in    std_logic_vector(2 downto 0);
      mst_hprot     : in    std_logic_vector(3 downto 0);
      mst_htrans    : in    std_logic_vector(1 downto 0);
      mst_hmastlock : in    std_logic;
      mst_hreadyout : out   std_logic;
      mst_hready    : in    std_logic;
      mst_hresp     : out   std_logic;

      -- AHB Master Interfaces; send data to AHB slaves
      slv_haddr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
      slv_haddr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
      slv_hsel       : out   std_logic_vector(SLAVES - 1 downto 0);
      slv_haddr      : out   std_logic_vector(PLEN - 1 downto 0);
      slv_hwdata     : out   std_logic_vector(XLEN - 1 downto 0);
      slv_hrdata     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
      slv_hwrite     : out   std_logic;
      slv_hsize      : out   std_logic_vector(2 downto 0);
      slv_hburst     : out   std_logic_vector(2 downto 0);
      slv_hprot      : out   std_logic_vector(3 downto 0);
      slv_htrans     : out   std_logic_vector(1 downto 0);
      slv_hmastlock  : out   std_logic;
      slv_hready     : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_hreadyout  : out   std_logic;
      slv_hresp      : in    std_logic_vector(SLAVES - 1 downto 0);

      -- Internal signals
      can_switch     : out   std_logic;
      slv_priority   : out   std_logic_vector(2 downto 0);
      master_granted : in    std_logic_vector(SLAVES - 1 downto 0)
    );
  end component peripheral_msi_master_port_ahb4;

  component peripheral_msi_slave_port_ahb4
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN    : integer := 64;
      XLEN    : integer := 64;
      MASTERS : integer := 5;
      SLAVES  : integer := 5
    );
    port (
      -- AHB4 clock, active-low reset and transfer signals.
      hclk     : in    std_logic;
      hreset_n : in    std_logic;

      -- AHB Slave Interfaces (receive data from AHB Masters)
      -- AHB Masters conect to these ports
      mst_priority  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_hsel      : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_haddr     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
      mst_hwdata    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
      mst_hrdata    : out   std_logic_vector(XLEN - 1 downto 0);
      mst_hwrite    : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_hsize     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_hburst    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_hprot     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
      mst_htrans    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
      mst_hmastlock : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_hready    : in    std_logic_vector(MASTERS - 1 downto 0); -- HREADY input from master-bus
      mst_hreadyout : out   std_logic;                              -- HREADYOUT output to master-bus
      mst_hresp     : out   std_logic;

      -- AHB Master Interfaces (send data to AHB slaves)
      -- AHB Slaves connect to these ports
      slv_hsel      : out   std_logic;
      slv_haddr     : out   std_logic_vector(PLEN - 1 downto 0);
      slv_hwdata    : out   std_logic_vector(XLEN - 1 downto 0);
      slv_hrdata    : in    std_logic_vector(XLEN - 1 downto 0);
      slv_hwrite    : out   std_logic;
      slv_hsize     : out   std_logic_vector(2 downto 0);
      slv_hburst    : out   std_logic_vector(2 downto 0);
      slv_hprot     : out   std_logic_vector(3 downto 0);
      slv_htrans    : out   std_logic_vector(1 downto 0);
      slv_hmastlock : out   std_logic;
      slv_hreadyout : out   std_logic;
      slv_hready    : in    std_logic;
      slv_hresp     : in    std_logic;

      -- Indicate when arbitration can change the selected master.
      can_switch     : in    std_logic_vector(MASTERS - 1 downto 0);
      granted_master : out   std_logic_vector(MASTERS - 1 downto 0)
    );
  end component peripheral_msi_slave_port_ahb4;

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------
  -- Collect signals from the master ports.
  signal from_mst_priority   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_hsel       : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal from_mst_haddr      : std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal from_mst_hwdata     : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
  signal to_mst_hrdata       : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
  signal from_mst_hwrite     : std_logic_vector(MASTERS - 1 downto 0);
  signal from_mst_hsize      : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_hburst     : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_hprot      : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal from_mst_htrans     : std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
  signal from_mst_hmastlock  : std_logic_vector(MASTERS - 1 downto 0);
  signal from_mst_hreadyout  : std_logic_vector(MASTERS - 1 downto 0);
  signal from_mst_can_switch : std_logic_vector(MASTERS - 1 downto 0);
  signal to_mst_hready       : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal to_mst_hresp        : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal to_mst_grant        : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);

  -- Route signals to the slave ports.
  signal to_slv_priority    : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_hsel        : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_haddr       : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal to_slv_hwdata      : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
  signal from_slv_hrdata    : std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
  signal to_slv_hwrite      : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_hsize       : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_hburst      : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_hprot       : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(3 downto 0);
  signal to_slv_htrans      : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(1 downto 0);
  signal to_slv_hmastlock   : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_hready      : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_can_switch  : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal from_slv_hreadyout : std_logic_vector(SLAVES - 1 downto 0);
  signal from_slv_hresp     : std_logic_vector(SLAVES - 1 downto 0);
  signal from_slv_grant     : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Hookup Master Interfaces

  gen_master_ports : for master_index in 0 to MASTERS - 1 generate
    -- Decode one master request stream.
    u_master_port : peripheral_msi_master_port_ahb4
      generic map (
        PLEN    => PLEN,
        XLEN    => XLEN,
        MASTERS => MASTERS,
        SLAVES  => SLAVES
      )
      port map (
        hreset_n => hreset_n,
        hclk     => hclk,

        -- AHB Slave Interfaces (receive data from AHB Masters)
        -- AHB Masters conect to these ports
        mst_priority  => mst_priority(master_index),
        mst_hsel      => mst_hsel(master_index),
        mst_haddr     => mst_haddr(master_index),
        mst_hwdata    => mst_hwdata(master_index),
        mst_hrdata    => mst_hrdata(master_index),
        mst_hwrite    => mst_hwrite(master_index),
        mst_hsize     => mst_hsize(master_index),
        mst_hburst    => mst_hburst(master_index),
        mst_hprot     => mst_hprot(master_index),
        mst_htrans    => mst_htrans(master_index),
        mst_hmastlock => mst_hmastlock(master_index),
        mst_hreadyout => mst_hreadyout(master_index),
        mst_hready    => mst_hready(master_index),
        mst_hresp     => mst_hresp(master_index),

        -- AHB Master Interfaces (send data to AHB slaves)
        -- AHB Slaves connect to these ports
        slv_haddr_mask => slv_addr_mask,
        slv_haddr_base => slv_addr_base,
        slv_priority   => from_mst_priority(master_index),
        slv_hsel       => from_mst_hsel(master_index),
        slv_haddr      => from_mst_haddr(master_index),
        slv_hwdata     => from_mst_hwdata(master_index),
        slv_hrdata     => to_mst_hrdata(master_index),
        slv_hwrite     => from_mst_hwrite(master_index),
        slv_hsize      => from_mst_hsize(master_index),
        slv_hburst     => from_mst_hburst(master_index),
        slv_hprot      => from_mst_hprot(master_index),
        slv_htrans     => from_mst_htrans(master_index),
        slv_hmastlock  => from_mst_hmastlock(master_index),
        slv_hready     => to_mst_hready(master_index),
        slv_hreadyout  => from_mst_hreadyout(master_index),
        slv_hresp      => to_mst_hresp(master_index),

        can_switch     => from_mst_can_switch(master_index),
        master_granted => to_mst_grant(master_index)
      );

  end generate gen_master_ports;

  -- wire mangling

  -- Master-->Slave

  gen_slave_requests : for slave_index in 0 to SLAVES - 1 generate
    -- Collect the request from each master for this target.

    gen_request_sources : for master_index in 0 to MASTERS - 1 generate
      to_slv_priority(slave_index)(master_index)   <= from_mst_priority(master_index);
      to_slv_hsel(slave_index)(master_index)       <= from_mst_hsel(master_index)(slave_index);
      to_slv_haddr(slave_index)(master_index)      <= from_mst_haddr(master_index);
      to_slv_hwdata(slave_index)(master_index)     <= from_mst_hwdata(master_index);
      to_slv_hwrite(slave_index)(master_index)     <= from_mst_hwrite(master_index);
      to_slv_hsize(slave_index)(master_index)      <= from_mst_hsize(master_index);
      to_slv_hburst(slave_index)(master_index)     <= from_mst_hburst(master_index);
      to_slv_hprot(slave_index)(master_index)      <= from_mst_hprot(master_index);
      to_slv_htrans(slave_index)(master_index)     <= from_mst_htrans(master_index);
      to_slv_hmastlock(slave_index)(master_index)  <= from_mst_hmastlock(master_index);
      to_slv_hready(slave_index)(master_index)     <= from_mst_hreadyout(master_index); -- feed Masters's HREADY signal to slave port
      to_slv_can_switch(slave_index)(master_index) <= from_mst_can_switch(master_index);
    end generate gen_request_sources;  -- next m

  end generate gen_slave_requests;  -- next s

  -- wire mangling

  -- Slave-->Master

  gen_master_responses : for master_index in 0 to MASTERS - 1 generate
    -- Route each target response back to this master.

    gen_response_sources : for slave_index in 0 to SLAVES - 1 generate
      to_mst_grant(master_index)(slave_index)  <= from_slv_grant(slave_index)(master_index);
      to_mst_hrdata(master_index)(slave_index) <= from_slv_hrdata(slave_index);
      to_mst_hready(master_index)(slave_index) <= from_slv_hreadyout(slave_index);
      to_mst_hresp(master_index)(slave_index)  <= from_slv_hresp(slave_index);
    end generate gen_response_sources;  -- next m

  end generate gen_master_responses;  -- next s

  -- Hookup Slave Interfaces

  gen_slave_ports : for slave_index in 0 to SLAVES - 1 generate
    -- Arbitrate requests for one target.
    u_slave_port : peripheral_msi_slave_port_ahb4
      generic map (
        PLEN    => PLEN,
        XLEN    => XLEN,
        MASTERS => MASTERS,
        SLAVES  => SLAVES
      )
      port map (
        hreset_n => hreset_n,
        hclk     => hclk,

        -- AHB Slave Interfaces (receive data from AHB Masters)
        -- AHB Masters connect to these ports
        mst_priority  => to_slv_priority(slave_index),
        mst_hsel      => to_slv_hsel(slave_index),
        mst_haddr     => to_slv_haddr(slave_index),
        mst_hwdata    => to_slv_hwdata(slave_index),
        mst_hrdata    => from_slv_hrdata(slave_index),
        mst_hwrite    => to_slv_hwrite(slave_index),
        mst_hsize     => to_slv_hsize(slave_index),
        mst_hburst    => to_slv_hburst(slave_index),
        mst_hprot     => to_slv_hprot(slave_index),
        mst_htrans    => to_slv_htrans(slave_index),
        mst_hmastlock => to_slv_hmastlock(slave_index),
        mst_hready    => to_slv_hready(slave_index),
        mst_hreadyout => from_slv_hreadyout(slave_index),
        mst_hresp     => from_slv_hresp(slave_index),

        -- AHB Master Interfaces (send data to AHB slaves)
        -- AHB Slaves connect to these ports
        slv_hsel      => slv_hsel(slave_index),
        slv_haddr     => slv_haddr(slave_index),
        slv_hwdata    => slv_hwdata(slave_index),
        slv_hrdata    => slv_hrdata(slave_index),
        slv_hwrite    => slv_hwrite(slave_index),
        slv_hsize     => slv_hsize(slave_index),
        slv_hburst    => slv_hburst(slave_index),
        slv_hprot     => slv_hprot(slave_index),
        slv_htrans    => slv_htrans(slave_index),
        slv_hmastlock => slv_hmastlock(slave_index),
        slv_hreadyout => slv_hreadyout(slave_index),
        slv_hready    => slv_hready(slave_index),
        slv_hresp     => slv_hresp(slave_index),

        -- Internal signals
        can_switch     => to_slv_can_switch(slave_index),
        granted_master => from_slv_grant(slave_index)
      );

  end generate gen_slave_ports;

end architecture rtl;
