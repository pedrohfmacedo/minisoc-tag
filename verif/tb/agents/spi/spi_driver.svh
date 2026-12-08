class spi_monitor extends uvm_monitor;
  `uvm_component_utils(spi_monitor)

  spi_cfg cfg;
  virtual spi_if vif;
  uvm_analysis_port #(spi_item) ap;

  bit pending_read;
  spi_item::spi_addr pending_addr;

  function new(string name = "spi_monitor",
               uvm_component parent = null);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  // BUILD PHASE
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(spi_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal("SPI_CFG",
        "spi_cfg was not provided to spi_monitor")

    if (!uvm_config_db#(virtual spi_if)::get(this, "", "vif", vif))
      `uvm_fatal("SPI_VIF",
        "spi_if was not provided to spi_monitor")
  endfunction

  // RUN PHASE
  task run_phase(uvm_phase phase);

    logic [39:0] mosi_frame;
    logic [39:0] miso_frame;
    bit complete;
    spi_item item;

    pending_read = 1'b0;

    forever begin

      // Capture physical SPI frame
      capture_frame(mosi_frame, miso_frame, complete);

      // Se não recebeu 40 bits
      if (!complete) begin 
        pending_read = 1'b0; // Cancel read pending
        continue; // Back to forever begin.,,,
      end

      // READ REQUEST
      if (mosi_frame[39] === 1'b1) begin

        // CHECK: SPI_READ_NOP
        if (pending_read)
          check_read_sequence("New READ REQUEST before pending READ NOP");

        pending_addr = spi_item::spi_addr'(mosi_frame[38:33]);
        pending_read = 1'b1;

        `uvm_info("SPI_MON",
          $sformatf("READ REQUEST addr=0x%02h", pending_addr),
          UVM_MEDIUM)
      end

      // WRITE OR NOP
      else if (mosi_frame[39] === 1'b0) begin

        // NOP FRAME
        if (mosi_frame[38:33] == spi_item::REG_NOP) begin

          if (pending_read) begin

            item = spi_item::type_id::create("item");

            item.is_read    = spi_item::SPI_READ;
            item.addr       = pending_addr;
            item.write_data = '0;
            item.read_data  = miso_frame[31:0];

            ap.write(item);

            `uvm_info("SPI_MON",
              $sformatf("READ addr=0x%02h data=0x%08h",
                item.addr, item.read_data), UVM_MEDIUM)

            pending_read = 1'b0;

          end
          else begin

            // CHECK: SPI_READ_NOP
            check_read_sequence(
              "NOP received without pending READ REQUEST", 1'b1);

          end
        end

        // NORMAL WRITE
        else begin

          // CHECK: SPI_READ_NOP
          if (pending_read) begin
            check_read_sequence(
              "WRITE received before pending READ NOP");

            pending_read = 1'b0;
          end

          item = spi_item::type_id::create("item");

          item.is_read    = spi_item::SPI_WRITE;
          item.addr       = spi_item::spi_addr'(mosi_frame[38:33]);
          item.write_data = mosi_frame[31:0];
          item.read_data  = '0;

          ap.write(item);

          `uvm_info("SPI_MON",
            $sformatf("WRITE addr=0x%02h data=0x%08h",
              item.addr, item.write_data), UVM_MEDIUM)
        end
      end

      else begin
        pending_read = 1'b0;
      end

    end

  endtask

  // CAPTURE SPI FRAME
  task capture_frame(
    output logic [39:0] mosi_frame,
    output logic [39:0] miso_frame,
    output bit complete
  );

    int unsigned bit_count;

    mosi_frame = '0;
    miso_frame = '0;
    complete   = 1'b0;
    bit_count  = 0;

    // Wait for SPI frame start
    @(negedge vif.spi_cs_n);

    forever begin

      @(posedge vif.spi_sclk or posedge vif.spi_cs_n);

      if (vif.spi_cs_n !== 1'b0)
        break;

      // SPI Mode 0: sample on rising edge
      if (bit_count < 40) begin
        mosi_frame[39-bit_count] = vif.spi_mosi;
        miso_frame[39-bit_count] = vif.spi_miso;
      end

      bit_count++;

    end

    // CHECK: SPI_FRAME_LENGTH
    complete = check_frame_length(bit_count);

  endtask

  // CHECK 1: SPI_FRAME_LENGTH
  function bit check_frame_length(int unsigned bit_count);

    if (bit_count != 40) begin

      `uvm_error("SPI_FRAME_LENGTH",
        $sformatf("Expected 40 bits, received %0d bits",
          bit_count))

      return 1'b0;

    end

    return 1'b1;

  endfunction

  // CHECK 2: SPI_READ_NOP
  function void check_read_sequence(
    string msg,
    bit warning_only = 1'b0
  );

    if (warning_only)
      `uvm_warning("SPI_READ_NOP", msg)
    else
      `uvm_error("SPI_READ_NOP", msg)

  endfunction

endclass

// class spi_driver extends uvm_driver #(spi_item);

//   `uvm_component_utils(spi_driver)

//   spi_cfg cfg;
//   virtual spi_if vif;

//   // Constructor
//   function new(string name = "spi_driver",
//                uvm_component parent = null);
//     super.new(name, parent);
//   endfunction

//   // Build phase
//   function void build_phase(uvm_phase phase);
//     super.build_phase(phase);

//     if (!uvm_config_db#(spi_cfg)::get(this, "", "cfg", cfg))
//       `uvm_fatal("SPI_CFG", "spi_cfg not provided")

//     if (!uvm_config_db#(virtual spi_if)::get(this, "", "vif", vif))
//       `uvm_fatal("SPI_VIF", "spi_if not provided")
//   endfunction

//   // Reset SPI signals
//   task reset_signals();
//     vif.spi_sclk = 1'b0;
//     vif.spi_cs_n = 1'b1;
//     vif.spi_mosi = 1'b0;
//   endtask

//   // Transfer one 40-bit SPI frame
    
//   task transfer_frame(
//     input  bit [39:0] tx_frame,
//     output logic [39:0] rx_frame,
//     input  int unsigned current_period
//   );

//     rx_frame = '0;

//     if (current_period < 40000)
//       `uvm_fatal("SPI_TIMING",
//         "SPI period must be >= 40000 ps")

//     // SPI Mode 0
//     vif.spi_sclk = 1'b0;
//     vif.spi_cs_n = 1'b0;

//     // CS setup time
//     #(current_period / 2 * 1ps);

//     for (int i = 39; i >= 0; i--) begin

//       // Set MOSI while SCLK is low
//       vif.spi_mosi = tx_frame[i];

//       #(current_period / 2 * 1ps);

//       // Rising edge
//       vif.spi_sclk = 1'b1;

//       // Capture MISO
//       #1ps;
//       rx_frame[i] = vif.spi_miso;

//       // Complete high half-period
//       #((current_period / 2 - 1) * 1ps);

//       // Falling edge
//       vif.spi_sclk = 1'b0;

//     end

//     // CS hold time
//     #(current_period / 2 * 1ps);

//     vif.spi_cs_n = 1'b1;
//     vif.spi_mosi = 1'b0;

//     // Inter-frame intervals
//     #(current_period * 2 * 1ps);

//   endtask


//   // SPI WRITE
//   task spi_write(spi_item req);

//     bit   [39:0] tx_frame;
//     logic [39:0] rx_frame;

//     tx_frame = {
//       1'b0,
//       req.addr,
//       1'b0,
//       req.write_data
//     };

//     transfer_frame(
//       tx_frame,
//       rx_frame,
//       req.period_ps
//     );

//   endtask

//   // SPI READ
//   task spi_read(spi_item req);

//     bit   [39:0] tx_frame;
//     logic [39:0] rx_frame;

//     // READ REQUEST
//     tx_frame = {
//       1'b1,
//       req.addr,
//       1'b0,
//       32'b0
//     };

//     transfer_frame(
//       tx_frame,
//       rx_frame,
//       req.period_ps
//     );

//     // NOP frame
//     tx_frame = {
//       1'b0,
//       spi_item::REG_NOP,
//       1'b0,
//       32'b0
//     };

//     transfer_frame(
//       tx_frame,
//       rx_frame,
//       req.period_ps
//     );

//     // Capture read data
//     req.read_data = rx_frame[31:0];

//   endtask

//   // Run phase
//   task run_phase(uvm_phase phase);

//     spi_item req;

//     reset_signals();

//     forever begin

//       seq_item_port.get_next_item(req);

//       if (req.is_read == spi_item::SPI_WRITE)
//         spi_write(req);
//       else
//         spi_read(req);

//       `uvm_info("SPI_DRIVER",
//         $sformatf("Transaction completed: %s",
//                   req.convert2string()),
//         UVM_MEDIUM)

//       seq_item_port.item_done();

//     end

//   endtask

// endclass
