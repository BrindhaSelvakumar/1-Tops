set_db init_lib_search_path "/home/install/FOUNDRY/digital/90nm/dig/lib"
set_db library slow.lib

read_hdl {
    soc_top.v
    ../risc/risc_core_top.v
    ../risc/fetch_stage.v
    ../risc/decode_stage.v
    ../risc/execute_stage.v
    ../risc/memory_stage.v
    ../risc/writeback_stage.v
    ../risc/if_id_reg.v
    ../risc/forwarding_unit.v
    ../risc/alu_ctrl_32.v
    ../risc/alu_32.v
    ../risc/main_ctrl.v
    ../risc/m_extension_unit.v
    ../risc/id_ex_reg.v
    ../risc/ex_mem_reg.v
    ../risc/mem_wb_reg.v
    ../risc/imm_gen.v
    ../risc/register_f.v
    ../risc/hazard_unit.v
    ../risc/add_32.v
    ../risc/prefix_adder_32.v
    ahbmemory/ahb_boot_rom.v
    ahbmemory/ahb_dbus_decoder.v
    ahbmemory/ahb_ibus_decoder.v
    ahbmemory/ahb_isram_slave.v
    ahbmemory/ahb_dsram_slave.v
    ahbmemory/ahb_slave_imux.v
    ahbmemory/ahb_slave_dmux.v
    bridge/ahb_apb_bridge.v
    bridge/apb_decoder.v
    peripherals/sync_fifo.v
    peripherals/uart_tx.v
    peripherals/uart_rx.v
    peripherals/timer_core.v
    peripherals/apb_uart.v
    peripherals/apb_timer.v
    peripherals/apb_spi_master.v
    peripherals/apb_spi.v
    peripherals/apb_plic.v
    peripherals/apb_gpio.v
    peripherals/apb_clic.v
}

elaborate soc_top
current_design soc_top

read_sdc constraints_top.sdc

check_design
check_timing


syn_generic
syn_map
syn_opt


write_hdl > soc_top_netlist.v
write_sdc > soc_top_output.sdc

report_area   > area.rpt
report_timing > timing.rpt
report_power  > power.rpt
report_qor    > qor.rpt

check_design
