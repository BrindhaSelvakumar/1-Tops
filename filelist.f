// ==============================================================
// 1-TOPS SoC RTL File List (Root Directory)
// ==============================================================

// RISC Core
risc/prefix_adder_32.v
risc/add_32.v
risc/alu_32.v
risc/alu_ctrl_32.v
risc/imm_gen.v
risc/register_f.v
risc/main_ctrl.v
risc/hazard_unit.v
risc/forwarding_unit.v
risc/m_extension_unit.v
risc/fetch_stage.v
risc/if_id_reg.v
risc/decode_stage.v
risc/id_ex_reg.v
risc/execute_stage.v
risc/ex_mem_reg.v
risc/memory_stage.v
risc/mem_wb_reg.v
risc/writeback_stage.v
risc/risc_core_top.v

// AHB Memory Subsystem
rtl/ahbmemory/ahb_boot_rom.v
rtl/ahbmemory/ahb_ibus_decoder.v
rtl/ahbmemory/ahb_dbus_decoder.v
rtl/ahbmemory/ahb_isram_slave.v
rtl/ahbmemory/ahb_dsram_slave.v
rtl/ahbmemory/ahb_slave_imux.v
rtl/ahbmemory/ahb_slave_dmux.v

// AHB to APB Bridge
rtl/bridge/apb_decoder.v
rtl/bridge/ahb_apb_bridge.v

// APB Peripherals
rtl/peripherals/sync_fifo.v
rtl/peripherals/uart_tx.v
rtl/peripherals/uart_rx.v
rtl/peripherals/timer_core.v
rtl/peripherals/apb_uart.v
rtl/peripherals/apb_timer.v
rtl/peripherals/apb_spi_master.v
rtl/peripherals/apb_spi.v
rtl/peripherals/apb_plic.v
rtl/peripherals/apb_gpio.v
rtl/peripherals/apb_clic.v

// SoC Top-Level
rtl/soc_top.v

