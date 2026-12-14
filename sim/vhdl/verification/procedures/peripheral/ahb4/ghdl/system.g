set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/core/vhdl_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/ahb4/peripheral_ahb4_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/bfm/ahb4/peripheral_bfm_master_ahb4.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/bfm/ahb4/peripheral_bfm_slave_ahb4.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/ahb4/peripheral_msi_master_port_ahb4.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/ahb4/peripheral_msi_slave_port_ahb4.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/ahb4/peripheral_msi_interface_ahb4.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/application/peripheral/ahb4/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/peripheral/ahb4/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/peripheral/ahb4/peripheral_testbench.vhd
