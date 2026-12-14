set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/core/vhdl_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/apb4/peripheral_apb4_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/bfm/apb4/peripheral_bfm_master_apb4.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/bfm/apb4/peripheral_bfm_slave_apb4.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/apb4/peripheral_msi_master_port_apb4.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/apb4/peripheral_msi_slave_port_apb4.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/apb4/peripheral_msi_interface_apb4.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/application/peripheral/apb4/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/peripheral/apb4/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/peripheral/apb4/peripheral_testbench.vhd
