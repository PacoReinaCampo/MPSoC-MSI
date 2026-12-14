set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/core/vhdl_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/tl/peripheral_tl_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/bfm/tl/peripheral_bfm_master_tl.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/bfm/tl/peripheral_bfm_slave_tl.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/tl/peripheral_msi_master_port_tl.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/tl/peripheral_msi_slave_port_tl.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/tl/peripheral_msi_interface_tl.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/application/peripheral/tl/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/peripheral/tl/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/peripheral/tl/peripheral_testbench.vhd
