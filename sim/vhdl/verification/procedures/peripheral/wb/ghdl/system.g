set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/core/vhdl_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/wb/peripheral_wb_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/bfm/wb/peripheral_bfm_master_wb.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/bfm/wb/peripheral_bfm_slave_wb.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/wb/peripheral_msi_master_port_wb.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/wb/peripheral_msi_slave_port_wb.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/wb/peripheral_msi_interface_wb.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/application/peripheral/wb/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/peripheral/wb/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/peripheral/wb/peripheral_testbench.vhd
