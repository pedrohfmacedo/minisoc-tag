module top_cov (
  input logic         clk,
  input logic         rst_n,
  input logic         sys_clk,
  input logic         sys_rst_n,
  input logic         aes_busy_sys,
  input logic         aes_done_sys,
  input logic         aes_error_sys,
  input logic         aes_start_pulse,
  input logic [4:0]   aes_state,
  input logic [127:0] aes_block_in,
  input logic         spi_cfg_pll_enable,
  input logic         pll_locked,
  input logic [1:0]   pll_div_sel_effective,
  input logic [2:0]   spi_cfg_mode,
  input logic [8:0]   spi_cfg_num_blocks,
  input logic         spi_cfg_start,
  input logic         spi_cfg_mem_sel_aes,
  input logic         cmd_valid_sys,
  input logic         cmd_rwb,
  input logic [5:0]   cmd_addr,
  input logic [31:0]  cmd_data,
  input logic         aes_busy_spi,
  input logic         spi_cs_n,
  input logic         mem_clk,
  // NOVO | Entradas adicionais para a cobertura Top-Down
  input logic [31:0]  spi_read_data_mux,
  input logic [8:0]   aes_blocks_done_sys,
  input logic         spi_cfg_decrypt
);

// Bottom
// sys_rst_n está variando? 
  covergroup cov_aes_internal_rst_cg @(posedge clk); 
    option.per_instance = 1;
    cov_aes_internal_rst_cp: coverpoint sys_rst_n {
      bins asserted = {0};
      bins deasserted = {1};
    }
  endgroup
  cov_aes_internal_rst_cg aes_rst_cov = new();

  covergroup cov_pll_div_lock_reset_cg @(posedge clk);
    option.per_instance = 1;
    effective_divisor: coverpoint pll_div_sel_effective {
      bins divide_by_1 = {2'b00};
      bins divide_by_2 = {2'b01};
      bins divide_by_4 = {2'b10};
      bins divide_by_8 = {2'b11};
    }
    pll_lock: coverpoint pll_locked {
      bins unlocked = {1'b0};
      bins locked = {1'b1};
    }
    internal_reset: coverpoint sys_rst_n {
      bins asserted = {1'b0};
      bins released = {1'b1};
    }
    divisor_lock_reset_cross: cross effective_divisor, pll_lock, internal_reset;
  endgroup
  cov_pll_div_lock_reset_cg pll_div_lock_reset_cov = new();

// Com o sys_rst_n liberado e o AES-BUSY = 1, o AES deve estar em algum estado de processamento
  covergroup cov_aes_data_cg @(posedge sys_clk);
    option.per_instance = 1;
    cov_aes_data_cp: coverpoint aes_block_in
      iff (sys_rst_n && aes_state == 5'd9) {
        bins zero = {128'h0};
        bins ones = {128'hFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF};
        bins alternating = {128'hAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA,
                            128'h55555555555555555555555555555555};
        bins others = default;
     }
  endgroup
  cov_aes_data_cg aes_data_cov = new();

 // Top
   // Reset global esta sendo assertado enquanto o aes está ocuapdo?
  cover_rst_during_active: cover property (
    @(negedge rst_n)
    aes_busy_sys
  );
  // PLL habilitada → PLL locked → sys_rst_n free.
  cover_pll_initialization: cover property (
    @(posedge clk)
    disable iff (!rst_n)
    $rose(spi_cfg_pll_enable)
    ##[1:$] pll_locked
    ##[1:$] $rose(sys_rst_n)
  );
 // Operação válida do AES: START → BUSY → DONE
  cover_aes_start_busy_done: cover property (
    @(posedge sys_clk)
    disable iff (!sys_rst_n)
    (aes_start_pulse &&
     aes_state == 5'd0 &&
     spi_cfg_mode <= 3'd5 &&
     spi_cfg_num_blocks inside {[1:256]})
    ##1 aes_busy_sys
    ##[1:$] (aes_done_sys && !aes_busy_sys && !aes_error_sys)
  );
 // Recebendo START enquanto o AES está ocupado, o START deve ser bloqueado
  cover_start_during_busy: cover property (
    @(posedge clk)
    disable iff (!rst_n)
    cmd_valid_sys &&
    !cmd_rwb &&
    cmd_addr == 6'h0B &&
    cmd_data[0] &&
    aes_busy_spi
  );
// Recebendo START sem PLL_LOCKED ou SPI_CFG_MEM_SEL_AES = 0, o START deve ser bloqueado
// Registre uma escrita SPI em AES-CONTROL com START = 1, mas PLL_LOCKED = 0 ou SPI_CFG_MEM_SEL_AES = 0
  cover_config_during_busy: cover property (
    @(posedge clk)
    disable iff (!rst_n)
    cmd_valid_sys &&
    !cmd_rwb &&
    (cmd_addr inside {[6'h00:6'h0B], 6'h0E}) &&
    aes_busy_spi
  );
// Registre se spi_cfg_start = 1, quando PLL_LOCKED = 0 ou SPI_CFG_MEM_SEL_AES = 0
  cover_start_without_prerequisites: cover property (
    @(posedge clk)
    disable iff (!rst_n)
    spi_cfg_start &&
    (!pll_locked || !spi_cfg_mem_sel_aes)
  );
// Registre se sys_rst_n = 1, mas PLL_LOCKED = 0
  cover_spi_memory_concurrent: cover property (
    @(posedge mem_clk)      // Avalie na pborda positiva do clock
    disable iff (!rst_n)    // Desabilite a cobertura durante o reset
    !spi_cs_n &&            // O chip select SPI está ativo (baixo) 
    !spi_cfg_mem_sel_aes    // A memória SPI não está selecionada para AES
  );

  // NOVO | Top-Down via sinais. Uma propriedade por cenário.
  // SPI e PLL usam o clock de referência, ativo mesmo antes do LOCK.
  bit version_seen, lock_seen;
  logic [1:0] last_divisor;
  wire version_read = cmd_valid_sys && cmd_rwb && cmd_addr == 6'h0D &&
                      spi_read_data_mux == 32'h0001_0100;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      version_seen <= 0;
      lock_seen    <= 0;
      last_divisor <= '0;
    end else begin
      if (version_read) version_seen <= 1;
      if (pll_locked) begin
        lock_seen    <= 1;
        last_divisor <= pll_div_sel_effective;
      end
    end
  end

  // 1. Primeira leitura interna de VERSION após reset global.
  cover_initialization: cover property (
    @(posedge clk) disable iff (!rst_n)
    version_read && !version_seen
  );

  // 2. AES em IDLE imediatamente antes da queda de rst_n.
  localparam logic [4:0] IDLE = 5'd0;
  cover_rst_idle: cover property (
    @(negedge rst_n) sys_rst_n && aes_state == IDLE
  );

  // 3. Comando SPI antes do primeiro LOCK após reset.
  cover_spi_before_lock: cover property (
    @(posedge clk) disable iff (!rst_n)
    cmd_valid_sys && !pll_locked && !lock_seen
  );

  // 4. Novo LOCK com divisor efetivo diferente do anterior.
  cover_pll_reconfig: cover property (
    @(posedge clk) disable iff (!rst_n)
    $rose(pll_locked) && lock_seen && pll_div_sel_effective != last_divisor
  );

  // 5. Configuração inválida aceita em IDLE seguida de ERROR.
  wire start_idle = aes_start_pulse && aes_state == IDLE;
  wire invalid_cfg = spi_cfg_mode > 5 || spi_cfg_num_blocks == 0 ||
                     spi_cfg_num_blocks > 256;

  cover_invalid_config: cover property (
    @(posedge sys_clk) disable iff (!sys_rst_n)
    (start_idle && invalid_cfg) ##1 aes_error_sys
  );

  // DONE permanece alto até o próximo START. Contamos só a subida.
  // Salvamos modo, blocos e direção no START para evitar mudanças
  // posteriores nos registradores SPI. O bit 0 indica decrypt.
  logic [12:0] active_cfg, previous_cfg;
  bit done_q, previous_valid;
  wire completed = aes_done_sys && !done_q && !aes_error_sys;

  always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n) begin
      done_q         <= 0;
      previous_valid <= 0;
      active_cfg     <= '0;
      previous_cfg   <= '0;
    end else begin
      done_q <= aes_done_sys;
      if (start_idle && !invalid_cfg)
        active_cfg <= {spi_cfg_mode, spi_cfg_num_blocks, spi_cfg_decrypt};
      if (completed) begin
        previous_cfg   <= active_cfg;
        previous_valid <= 1;
      end
    end
  end

  // 6. Duas conclusões com sucesso sem reset global.
  cover_multiple_operations: cover property (
    @(posedge sys_clk) disable iff (!rst_n)
    (sys_rst_n && completed) ##[1:$] (sys_rst_n && completed)
  );

  // 7. Mudou modo, número de blocos ou direção entre dois sucessos.
  cover_reconfig: cover property (
    @(posedge sys_clk) disable iff (!sys_rst_n)
    completed && previous_valid && active_cfg != previous_cfg
  );

  // 8. Encrypt seguido de decrypt entre operações bem-sucedidas.
  // Não exige a mesma chave, IV, contador ou conteúdo da RAM.
  cover_encrypt_decrypt: cover property (
    @(posedge sys_clk) disable iff (!sys_rst_n)
    completed && previous_valid && !previous_cfg[0] && active_cfg[0]
  );

  // 9. Usuário entrega a RAM ao AES e recupera o controle.
  cover_mem_ownership: cover property (
    @(posedge clk) disable iff (!rst_n)
    $rose(spi_cfg_mem_sel_aes) ##[1:$] $fell(spi_cfg_mem_sel_aes)
  );

  // 10 e 11. Blocos processados pelo AES. A leitura da RAM e a
  // comparação dos resultados ficam fora destas propriedades.
  cover_single_block: cover property (
    @(posedge sys_clk) disable iff (!sys_rst_n)
    completed && aes_blocks_done_sys == 1
  );

  cover_multiple_blocks: cover property (
    @(posedge sys_clk) disable iff (!sys_rst_n)
    completed && (aes_blocks_done_sys inside {[2:256]})
  );
endmodule
