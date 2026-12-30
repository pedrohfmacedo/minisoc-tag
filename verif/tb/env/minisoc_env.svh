class minisoc_env extends uvm_env;
  `uvm_component_utils(minisoc_env)

  minisoc_env_cfg cfg;
  clk_agent       clk_agt;
  rst_agent       rst_agt;
  mem_agent       mem_agt;
  spi_agent       spi_agt;
  minisoc_ref_mod ref_mod; 
  minisoc_scb scb;
  minisoc_cov cov;
  minisoc_check check_comp;

  // add virtual
  minisoc_virtual_sequencer_t vseqr;

  function new(string name = "minisoc_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(minisoc_env_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal("ENV_CFG", "minisoc_env_cfg was not provided to minisoc_env")

    uvm_config_db#(clk_cfg)::set(this, "clk_agt", "cfg", cfg.clk_cfg_h);
    uvm_config_db#(rst_cfg)::set(this, "rst_agt", "cfg", cfg.rst_cfg_h);
    uvm_config_db#(mem_cfg)::set(this, "mem_agt", "cfg", cfg.mem_cfg_h);
    uvm_config_db#(spi_cfg)::set(this, "spi_agt", "cfg", cfg.spi_cfg_h);

    clk_agt = clk_agent::type_id::create("clk_agt", this);
    rst_agt = rst_agent::type_id::create("rst_agt", this);
    mem_agt = mem_agent::type_id::create("mem_agt", this);
    spi_agt = spi_agent::type_id::create("spi_agt", this);
    vseqr = minisoc_virtual_sequencer_t::type_id::create("vseqr", this); // ad vsqr
    ref_mod = minisoc_ref_mod::type_id::create("ref_mod", this);
    scb = minisoc_scb::type_id::create("scb", this);
    cov = minisoc_cov::type_id::create("cov", this);
    check_comp = minisoc_check::type_id::create("check_comp", this);
  endfunction

  // Sequencer connects no env
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    vseqr.clk_sqr = clk_agt.clk_seqr;
    vseqr.rst_sqr = rst_agt.rst_seq;
    vseqr.mem_sqr = mem_agt.mem_seqr;
    vseqr.spi_sqr = spi_agt.spi_seqr;
    // Reference Model connections
    spi_agt.spi_mon.ap.connect(ref_mod.spi_imp);
    mem_agt.mem_mon.ap.connect(ref_mod.mem_imp);
    rst_agt.rst_mon.ap.connect(ref_mod.rst_imp);
    spi_agt.spi_mon.ap.connect(check_comp.spi_imp);
    // Coverage connections
    spi_agt.spi_mon.ap.connect(cov.spi_imp);
    mem_agt.mem_mon.ap.connect(cov.mem_imp);
    rst_agt.rst_mon.ap.connect(cov.rst_imp);
    // Scoreboard connections
    ref_mod.expected_ap.connect(scb.expected_fifo.analysis_export);
    mem_agt.mem_mon.ap.connect(scb.actual_fifo.analysis_export);

    /*
    // Versao 1: uvm_analysis_imp.
    // ref_mod.expected_ap.connect(scb.expected_imp);
    // mem_agt.mem_mon.ap.connect(scb.actual_imp);
    //
    // Versao 3: uvm_fifo.
    // Os itens precisam chegar pelos write_expected/write_actual
    // dos analysis_imp e depois ser enviados com try_put().
    // ref_mod.expected_ap.connect(scb.expected_imp);
    // mem_agt.mem_mon.ap.connect(scb.actual_imp);
    */
  endfunction

endclass
