set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/core/vhdl_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/bb/peripheral_bb_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/bfm/bb/peripheral_bfm_master_bb.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/bfm/bb/peripheral_bfm_slave_bb.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/bb/peripheral_msi_master_port_bb.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/bb/peripheral_msi_slave_port_bb.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/bb/peripheral_msi_interface_bb.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/application/peripheral/bb/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/peripheral/bb/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/peripheral/bb/peripheral_testbench.vhd
