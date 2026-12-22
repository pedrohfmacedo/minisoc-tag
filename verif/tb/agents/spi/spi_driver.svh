class spi_driver extends uvm_driver #(spi_item);

  `uvm_component_utils(spi_driver)

  spi_cfg cfg;
  virtual spi_if vif;

  // Constructor
  function new(string name = "spi_driver",
               uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // Build phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(spi_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal("SPI_CFG", "spi_cfg not provided")

    if (!uvm_config_db#(virtual spi_if)::get(this, "", "vif", vif))
      `uvm_fatal("SPI_VIF", "spi_if not provided")
  endfunction

  // Reset SPI signals
  task reset_signals();
    vif.spi_sclk = 1'b0;
    vif.spi_cs_n = 1'b1;
    vif.spi_mosi = 1'b0;
  endtask

  // Transfer one 40-bit SPI frame
    
  task transfer_frame(
    input  bit [39:0] tx_frame,
    output logic [39:0] rx_frame,
    input  int unsigned current_period
  );

    rx_frame = '0;

    if (current_period < 40000)
      `uvm_fatal("SPI_TIMING",
        "SPI period must be >= 40000 ps")

    // SPI Mode 0
    vif.spi_sclk = 1'b0;
    vif.spi_cs_n = 1'b0;

    // CS setup time
    #(current_period / 2 * 1ps);

    for (int i = 39; i >= 0; i--) begin

      // Set MOSI while SCLK is low
      vif.spi_mosi = tx_frame[i];

      #(current_period / 2 * 1ps);

      // Rising edge
      vif.spi_sclk = 1'b1;

      // Capture MISO
      #1ps;
      rx_frame[i] = vif.spi_miso;

      // Complete high half-period
      #((current_period / 2 - 1) * 1ps);

      // Falling edge
      vif.spi_sclk = 1'b0;

    end

    // CS hold time
    #(current_period / 2 * 1ps);

    vif.spi_cs_n = 1'b1;
    vif.spi_mosi = 1'b0;

    // Inter-frame intervals
    #(current_period * 2 * 1ps);

  endtask


  // SPI WRITE
  task spi_write(spi_item req);

    bit   [39:0] tx_frame;
    logic [39:0] rx_frame;

    tx_frame = {
      1'b0,
      req.addr,
      1'b0,
      req.write_data
    };

    transfer_frame(
      tx_frame,
      rx_frame,
      req.period_ps
    );

  endtask

  // SPI READ
  task spi_read(spi_item req);

    bit   [39:0] tx_frame;
    logic [39:0] rx_frame;

    // READ REQUEST
    tx_frame = {
      1'b1,
      req.addr,
      1'b0,
      32'b0
    };

    transfer_frame(
      tx_frame,
      rx_frame,
      req.period_ps
    );

    // NOP frame
    tx_frame = {
      1'b0,
      spi_item::REG_NOP,
      1'b0,
      32'b0
    };

    transfer_frame(
      tx_frame,
      rx_frame,
      req.period_ps
    );

    // Capture read data
    req.read_data = rx_frame[31:0];

  endtask

  // Run phase
  task run_phase(uvm_phase phase);

    spi_item req;

    reset_signals();

    forever begin

      seq_item_port.get_next_item(req);

      if (req.is_read == spi_item::SPI_WRITE)
        spi_write(req);
      else
        spi_read(req);

      `uvm_info("SPI_DRIVER",
        $sformatf("Transaction completed: %s",
                  req.convert2string()),
        UVM_MEDIUM)

      seq_item_port.item_done();

    end

  endtask

endclass
