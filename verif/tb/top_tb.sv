module top_tb;
  timeunit 1ps;
  timeprecision 1ps;
  import uvm_pkg::*;
  import minisoc_pkg::*;

  // Interfaces dirigidas pelos agentes UVM
  clk_if clk_vif();
  rst_if rst_vif(.clk(clk_vif.clk));
  mem_if mem_vif();
  spi_if spi_vif();

  minisoc_env_cfg env_cfg;

  // DUT
  minisoc_top dut (
    .clk         (clk_vif.clk),
    .rst_n       (rst_vif.rst_n),
    // SPI interface
    .spi_sclk    (spi_vif.spi_sclk),
    .spi_cs_n    (spi_vif.spi_cs_n),
    .spi_mosi    (spi_vif.spi_mosi),
    .spi_miso    (spi_vif.spi_miso),
    // Memory interface
    .mem_clk     (mem_vif.mem_clk),
    .mem_i_data  (mem_vif.mem_i_data),
    .mem_i_wr_en (mem_vif.mem_i_wr_en),
    .mem_i_addr  (mem_vif.mem_i_addr),
    .mem_o_data  (mem_vif.mem_o_data)
  );

  top_assertions dut_assertions (
    .clk                  (clk_vif.clk),
    .rst_n                (rst_vif.rst_n),
    .cmd_valid_sys        (dut.u_spi.cmd_valid_sys),
    .cmd_rwb              (dut.u_spi.cmd_rwb),
    .cmd_addr             (dut.u_spi.cmd_addr),
    .cmd_data             (dut.u_spi.cmd_data),
    .aes_busy_spi         (dut.aes_busy_spi),
    .spi_cfg_start        (dut.spi_cfg_start),
    .spi_cfg_key          (dut.spi_cfg_key),
    .spi_cfg_iv           (dut.spi_cfg_iv),
    .spi_cfg_counter      (dut.spi_cfg_counter),
    .spi_cfg_mode         (dut.spi_cfg_mode),
    .spi_cfg_decrypt      (dut.spi_cfg_decrypt),
    .spi_cfg_num_blocks   (dut.spi_cfg_num_blocks),
    .spi_cfg_mem_sel_aes  (dut.spi_cfg_mem_sel_aes),
    .spi_cfg_pll_enable   (dut.spi_cfg_pll_enable),
    .spi_cfg_pll_div_sel  (dut.spi_cfg_pll_div_sel),
    .pll_locked           (dut.pll_locked),
    .start_toggle_ref     (dut.start_toggle_ref),
    .sys_rst_n            (dut.sys_rst_n)
  );

  top_cov dut_coverage (
    .clk                  (clk_vif.clk),
    .rst_n                (rst_vif.rst_n),
    .sys_clk              (dut.sys_clk),
    .sys_rst_n            (dut.sys_rst_n),
    .aes_busy_sys         (dut.aes_busy_sys),
    .aes_done_sys         (dut.aes_done_sys),
    .aes_error_sys        (dut.aes_error_sys),
    .aes_start_pulse      (dut.u_aes.start_pulse),
    .aes_state            (dut.u_aes.state_q),
    .aes_block_in         (dut.u_aes.block_in_q),
    .spi_cfg_pll_enable   (dut.spi_cfg_pll_enable),
    .pll_locked           (dut.pll_locked),
    .pll_div_sel_effective(dut.u_pll.div_sel_latched),
    .spi_cfg_mode         (dut.spi_cfg_mode),
    .spi_cfg_num_blocks   (dut.spi_cfg_num_blocks),
    .spi_cfg_start        (dut.spi_cfg_start),
    .spi_cfg_mem_sel_aes  (dut.spi_cfg_mem_sel_aes),
    .cmd_valid_sys        (dut.u_spi.cmd_valid_sys),
    .cmd_rwb              (dut.u_spi.cmd_rwb),
    .cmd_addr             (dut.u_spi.cmd_addr),
    .cmd_data             (dut.u_spi.cmd_data),
    .aes_busy_spi         (dut.aes_busy_spi),
    .spi_cs_n             (spi_vif.spi_cs_n),
    .mem_clk              (mem_vif.mem_clk),
    .spi_read_data_mux    (dut.u_spi.read_data_mux),
    .aes_blocks_done_sys  (dut.aes_blocks_done_sys),
    .spi_cfg_decrypt      (dut.spi_cfg_decrypt)
  );

  initial begin
    env_cfg = minisoc_env_cfg::type_id::create("env_cfg");
    // Clock configuration
    env_cfg.clk_cfg_h.vif = clk_vif;
    // Reset configuration
    env_cfg.rst_cfg_h.vif = rst_vif;
    // Memory configuration
    env_cfg.mem_cfg_h.vif = mem_vif;
    // SPI configuration
    env_cfg.spi_cfg_h.vif = spi_vif;

    uvm_config_db#(minisoc_env_cfg)::set(null,"uvm_test_top.env","cfg",env_cfg);
    run_test();
  end

  initial begin
    // Geracao opcional de ondas: executar com +DUMP_VCD
    if ($test$plusargs("DUMP_VCD")) begin
      $dumpfile("minisoc.vcd");
      $dumpvars(
        0,
        clk_vif.clk,
        rst_vif.rst_n,
        dut.sys_rst_n,
        dut.pll_locked,
        spi_vif.spi_sclk,
        spi_vif.spi_cs_n,
        spi_vif.spi_mosi,
        spi_vif.spi_miso
      );
    end
  end
endmodule
