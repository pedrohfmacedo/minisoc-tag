// Verificar apenas os sinais internos do dut
// principalmente as transições de estado do spi e do aes
// não estamos buscanod apenas comparar os resutlados, mas uma forma de verificar essa spec que foi dado
module top_assertions (
  input logic         clk,
  input logic         rst_n,
  input logic         cmd_valid_sys,
  input logic         cmd_rwb,
  input logic [5:0]   cmd_addr,
  input logic [31:0]  cmd_data,
  input logic         aes_busy_spi,
  input logic         spi_cfg_start,
  input logic [127:0] spi_cfg_key,
  input logic [127:0] spi_cfg_iv,
  input logic [63:0]  spi_cfg_counter,
  input logic [2:0]   spi_cfg_mode,
  input logic         spi_cfg_decrypt,
  input logic [8:0]   spi_cfg_num_blocks,
  input logic         spi_cfg_mem_sel_aes,
  input logic         spi_cfg_pll_enable,
  input logic [1:0]   spi_cfg_pll_div_sel,
  input logic         pll_locked,
  input logic         start_toggle_ref,
  input logic         sys_rst_n
);

  // Chega alguam escrtia spi em AES-CONTROL com START = 1 |
  // Se o AES-BUSY = 1, o START deve ser bloqueado
  assert_start_blocked_busy: assert property ( 
    @(posedge clk)
    disable iff (!rst_n)
    (cmd_valid_sys && !cmd_rwb && cmd_addr == 6'h0B && cmd_data[0] && aes_busy_spi)
    |=> !spi_cfg_start ) 
  else $error("[ASSERT] START accepted during BUSY");

 // Enquanto o AES-BUSY = 1, nenhuma configuração deve ser alterada
  assert_config_blocked_busy: assert property (
    @(posedge clk)
    disable iff (!rst_n)
    (cmd_valid_sys && !cmd_rwb && aes_busy_spi)
    |=> $stable({
      spi_cfg_key,
      spi_cfg_iv,
      spi_cfg_counter,
      spi_cfg_mode,
      spi_cfg_decrypt,
      spi_cfg_num_blocks,
      spi_cfg_mem_sel_aes,
      spi_cfg_pll_enable,
      spi_cfg_pll_div_sel
    })
  ) else $error("[ASSERT] Configuration changed during BUSY");

 // Se SPI_CFG_START = 1, o START deve ser encaminhado para o AES apenas se PLL_LOCKED = 1 e SPI_CFG_MEM_SEL_AES = 1
  assert_start_prerequisites: assert property (
    @(posedge clk)
    disable iff (!rst_n)
    (spi_cfg_start && (!pll_locked || !spi_cfg_mem_sel_aes))
    |=> $stable(start_toggle_ref)) 
    else $error("[ASSERT] Invalid START forwarded to AES");

 // Quando sys_rst_n = 1, o PLL_LOCKED deve ser 1
  assert_pll_reset_release: assert property (@(posedge sys_rst_n) pll_locked) 
    else $error("[ASSERT] Reset released without PLL lock");

endmodule
