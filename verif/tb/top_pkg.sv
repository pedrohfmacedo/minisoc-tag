`include "agents/clk/clk_params_pkg.sv"
`include "agents/rst/rst_params_pkg.sv"
`include "agents/mem/mem_params_pkg.sv"
`include "agents/spi/spi_params_pkg.sv"

package minisoc_pkg;

  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  // ================================================================
  // ===================         A G E N T        ===================
  // ================================================================
  // Clock agent
  `include "agents/clk/clk_cfg.svh"
  `include "agents/clk/clk_item.svh"
  `include "agents/clk/clk_sequencer.svh"
  `include "agents/clk/clk_driver.svh"
  `include "agents/clk/clk_monitor.svh"
  `include "agents/clk/clk_agent.svh"

  // Reset agent
  `include "agents/rst/rst_item.svh"
  `include "agents/rst/rst_cfg.svh"
  `include "agents/rst/rst_sequencer.svh"
  `include "agents/rst/rst_driver.svh"
  `include "agents/rst/rst_monitor.svh"
  `include "agents/rst/rst_agent.svh"

  // Memory agent
  `include "agents/mem/mem_item.svh"
  `include "agents/mem/mem_cfg.svh"
  `include "agents/mem/mem_sequencer.svh" 
  `include "agents/mem/mem_driver.svh"
  `include "agents/mem/mem_monitor.svh"
  `include "agents/mem/mem_agent.sv"

  // SPI agent

  `include "agents/spi/spi_item.svh"
  `include "agents/spi/spi_cfg.svh"
  `include "agents/spi/spi_sequencer.svh"
  `include "agents/spi/spi_driver.svh"
  `include "agents/spi/spi_monitor.svh"
  `include "agents/spi/spi_agent.sv"

  // Reference Model DPI-C interface
  `include "refmod/aes_lib.svh"
  // Reference Model
  `include "refmod/minisoc_ref_mod.svh"

  // ================================================================
  // ===================         E N V            ===================
  // ================================================================
  // Environment
  `include "env/minisoc_env_cfg.svh"
  `include "env/minisoc_virtual_sequencer.svh"
  `include "env/minisoc_scb.svh"
  `include "env/minisoc_cov.svh"
  `include "env/minisoc_checker.svh"

  typedef minisoc_virtual_sequencer #(

    .virtual_item_t(uvm_sequence_item),

    .SPI_PARAMS(spi_params_pkg::SPI_PARAMS),
    .spi_item_t(spi_item),

    .MEM_PARAMS(mem_params_pkg::MEM_PARAMS),
    .mem_item_t(mem_item),

    .CLK_PARAMS(clk_params_pkg::CLK_PARAMS),
    .clk_item_t(clk_item),

    .RST_PARAMS(rst_params_pkg::RST_PARAMS),
    .rst_item_t(rst_item)

) minisoc_virtual_sequencer_t;

  `include "env/minisoc_env.svh"

  // ================================================================
  // ===================      S E Q U E N C E     ===================
  // ================================================================

  // Clock sequences
  `include "sequences/clk/clk_sequence.svh"
  `include "sequences/clk/clk_2ghz_sequence.svh"
  `include "sequences/clk/clk_500ps_then_1ns_sequence.svh"

  // Reset sequences
  `include "sequences/rst/rst_sequence.svh"
  `include "sequences/rst/rst_async_assert_sync_deassert_sequence.svh"
  `include "sequences/rst/rst_fully_async_sequence.svh"
  `include "sequences/rst/rst_async_pulse_train_sequence.svh"

  // Memory sequences
  `include "sequences/mem/mem_sequence_base.svh"
  `include "sequences/mem/mem_write_sequence.svh"
  `include "sequences/mem/mem_read_sequence.svh"
  `include "sequences/mem/mem_random_sequence.svh"
  `include "sequences/mem/mem_ditl_read_sequence.svh"
  `include "sequences/mem/mem_ditl_write_sequence.svh"
  `include "sequences/mem/mem_ditl_sequence.svh"
  `include "sequences/mem/mem_sequence.svh"

  // SPI sequences
  `include "sequences/spi/spi_sequence_base.svh"
  `include "sequences/spi/spi_control_sequence.svh"
  `include "sequences/spi/spi_ditl_sequence.svh"
  `include "sequences/spi/spi_ditl_start_sequence.svh"
  `include "sequences/spi/spi_ditl_status_sequence.svh"
  `include "sequences/spi/spi_num_blocks_sequence.svh"
  `include "sequences/spi/spi_random_sequence.svh"
  `include "sequences/spi/spi_read_sequence.svh"
  `include "sequences/spi/spi_status_sequence.svh"
  `include "sequences/spi/spi_write_sequence.svh"
  `include "sequences/spi/spi_write_read_random_sequence.svh"
  `include "sequences/spi/spi_write_read_sequence.svh"
  `include "sequences/spi/spi_sequence.svh"

  // MINISOC sequences
  `include "sequences/soc/minisoc_virtual_base_sequence.svh"
  `include "sequences/soc/minisoc_virtual_smoke_sequence.svh"
  `include "sequences/soc/minisoc_aes_base_sequence.svh"

  `include "sequences/soc/simple/minisoc_cbc_sequence.svh"
  `include "sequences/soc/simple/minisoc_cfb_sequence.svh"
  `include "sequences/soc/simple/minisoc_ctr_sequence.svh"
  `include "sequences/soc/simple/minisoc_ecb_sequence.svh"
  `include "sequences/soc/simple/minisoc_ofb_sequence.svh"
  `include "sequences/soc/simple/minisoc_pcbc_sequence.svh"
  `include "sequences/soc/simple/minisoc_simple_all_sequence.svh"
  `include "sequences/soc/multiple/minisoc_multiple_pcbc_sequence.svh"
  `include "sequences/soc/multiple/minisoc_multiple_cbc_sequence.svh"
  `include "sequences/soc/multiple/minisoc_multiple_ecb_sequence.svh"
  `include "sequences/soc/multiple/minisoc_multiple_cfb_sequence.svh"
  `include "sequences/soc/multiple/minisoc_multiple_ofb_sequence.svh"
  `include "sequences/soc/multiple/minisoc_multiple_ctr_sequence.svh"
  `include "sequences/soc/multiple/minisoc_multiple_all_sequence.svh"
  `include "sequences/soc/random/minisoc_random_ecb_sequence.svh"
  `include "sequences/soc/random/minisoc_random_cbc_sequence.svh"
  `include "sequences/soc/random/minisoc_random_pcbc_sequence.svh"
  `include "sequences/soc/random/minisoc_random_cfb_sequence.svh"
  `include "sequences/soc/random/minisoc_random_ofb_sequence.svh"
  `include "sequences/soc/random/minisoc_random_ctr_sequence.svh"
  `include "sequences/soc/random/minisoc_random_all_sequence.svh"
  `include "sequences/soc/random/minisoc_random_full_sequence.svh"
  `include "sequences/soc/link/minisoc_link_ecb_sequence.svh"
  `include "sequences/soc/link/minisoc_link_cbc_sequence.svh"
  `include "sequences/soc/link/minisoc_link_pcbc_sequence.svh"
  `include "sequences/soc/link/minisoc_link_cfb_sequence.svh"
  `include "sequences/soc/link/minisoc_link_ofb_sequence.svh"
  `include "sequences/soc/link/minisoc_link_ctr_sequence.svh"
  `include "sequences/soc/link/minisoc_link_all_sequence.svh"
  `include "sequences/soc/stress/minisoc_stress_sequence.svh"
  `include "sequences/soc/reset/minisoc_back_to_back_sequence.svh"
  `include "sequences/soc/reset/minisoc_reset_busy_on_sequence.svh"
  `include "sequences/soc/config/minisoc_reconfig_sequence.svh"
  `include "sequences/soc/councorrent/minisoc_concurrent_acess_sequence.svh"



  // ================================================================
  // ===================          T E S T         ===================
  // ================================================================

  // Tests
  `include "tests/soc/minisoc_test_base.svh"

  // Clock tests
  `include "tests/clk/minisoc_test_clock.svh"
 // `include "tests/clk/minisoc_test_clk_2ghz.svh"

  // Reset tests
  `include "tests/rst/minisoc_reset_test.svh"
  `include "tests/rst/minisoc_test_reset.svh"
  `include "tests/rst/minisoc_test_reset_all.svh"
  // Memory tests
  `include "tests/mem/minisoc_test_mem_base.svh"
  `include "tests/mem/minisoc_test_mem_write.svh"
  `include "tests/mem/minisoc_test_mem_read.svh"
  `include "tests/mem/minisoc_test_mem_random.svh"
  //`include "tests/mem/minisoc_test_mem_mix.svh"
  //`include "tests/mem/minisoc_test_mem.svh"

  // SPI tests
  `include "tests/spi/minisoc_test_spi_control.svh"
  `include "tests/spi/minisoc_test_spi_read.svh"
  `include "tests/spi/minisoc_test_spi_write_read.svh"
  `include "tests/spi/minisoc_test_spi_write.svh"
  `include "tests/spi/minisoc_test_spi.svh"
  `include "tests/spi/minisoc_test_spi_all.svh"
  
  // SoC integration tests
  `include "tests/soc/minisoc_test_reset_clock.svh"
  `include "tests/soc/minisoc_test_smoke.svh"

  `include "tests/soc/simple/minisoc_test_cbc.svh"
  `include "tests/soc/simple/minisoc_test_cfb.svh"
  `include "tests/soc/simple/minisoc_test_ctr.svh"
  `include "tests/soc/simple/minisoc_test_ecb.svh" 
  `include "tests/soc/simple/minisoc_test_ofb.svh"
  `include "tests/soc/simple/minisoc_test_pcbc.svh"
  `include "tests/soc/simple/minisoc_test_simple_all.svh"
  `include "tests/soc/multiple/minisoc_test_multiple_ecb.svh"
  `include "tests/soc/multiple/minisoc_test_multiple_cbc.svh"
  `include "tests/soc/multiple/minisoc_test_multiple_pcbc.svh"
  `include "tests/soc/multiple/minisoc_test_multiple_cfb.svh"
  `include "tests/soc/multiple/minisoc_test_multiple_ofb.svh"
  `include "tests/soc/multiple/minisoc_test_multiple_ctr.svh"
  `include "tests/soc/multiple/minisoc_test_multiple_all.svh"
  `include "tests/soc/random/minisoc_test_random_ecb.svh"
  `include "tests/soc/random/minisoc_test_random_cbc.svh"
  `include "tests/soc/random/minisoc_test_random_pcbc.svh"
  `include "tests/soc/random/minisoc_test_random_cfb.svh"
  `include "tests/soc/random/minisoc_test_random_ofb.svh"
  `include "tests/soc/random/minisoc_test_random_ctr.svh"
  `include "tests/soc/random/minisoc_test_random_all.svh"
  `include "tests/soc/random/minisoc_test_random_full.svh"
  `include "tests/soc/link/minisoc_test_link_ecb.svh"
  `include "tests/soc/link/minisoc_test_link_cbc.svh"
  `include "tests/soc/link/minisoc_test_link_pcbc.svh"
  `include "tests/soc/link/minisoc_test_link_cfb.svh"
  `include "tests/soc/link/minisoc_test_link_ofb.svh"
  `include "tests/soc/link/minisoc_test_link_ctr.svh"
  `include "tests/soc/link/minisoc_test_link_all.svh"
  `include "tests/soc/stress/minisoc_test_stress.svh"
  `include "tests/soc/reset/minisoc_test_back_to_back.svh"
  `include "tests/soc/reset/minisoc_test_reset_busy_on.svh"
  `include "tests/soc/config/minisoc_test_reconfig.svh"
  `include "tests/soc/concurrent/minisoc_test_concurrent_access.svh"
  
endpackage