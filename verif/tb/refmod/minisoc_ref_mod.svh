`ifndef MINISOC_REF_MOD_SVH
`define MINISOC_REF_MOD_SVH

`uvm_analysis_imp_decl(_spi)
`uvm_analysis_imp_decl(_mem)
`uvm_analysis_imp_decl(_rst)

class minisoc_ref_mod extends uvm_component;

    `uvm_component_utils(minisoc_ref_mod)

    // ========================================================
    // TLM INTERFACES
    // ========================================================

    uvm_analysis_imp_spi #(spi_item, minisoc_ref_mod) spi_imp;
    uvm_analysis_imp_mem #(mem_item, minisoc_ref_mod) mem_imp;
    uvm_analysis_imp_rst #(rst_item, minisoc_ref_mod) rst_imp;

    uvm_analysis_port #(mem_item) expected_ap;


    // ========================================================
    // AES MODES
    // ========================================================

    typedef enum bit [2:0] {
        AES_ECB  = 3'b000,
        AES_CBC  = 3'b001,
        AES_PCBC = 3'b010,
        AES_CFB  = 3'b011,
        AES_OFB  = 3'b100,
        AES_CTR  = 3'b101
    } aes_mode_e;


    // ========================================================
    // CONSTANTS
    // ========================================================

    localparam int MEM_DEPTH       = 1024;
    localparam int MAX_BLOCKS      = 256;
    localparam int WORDS_PER_BLOCK = 4;


    // ========================================================
    // AES CONFIGURATION REGISTERS
    // ========================================================

    bit [127:0]  key;
    bit [127:0]  iv;
    bit [63:0]   counter;
    bit [2:0]    mode;
    bit          decrypt;
    int unsigned num_blocks;


    // ========================================================
    // SYSTEM CONFIGURATION REGISTERS
    // ========================================================

    bit       mem_sel_aes;
    bit       pll_enable;
    bit       pll_locked;
    bit [1:0] pll_div_sel;


    // ========================================================
    // EXPECTED AES OPERATION STATE
    // ========================================================

    bit       busy;
    bit       done;
    bit       error;
    bit [8:0] blocks_done;


    // ========================================================
    // OBSERVED DUT STATUS
    // ========================================================

    logic       observed_busy;
    logic       observed_done;
    logic       observed_error;
    logic [8:0] observed_blocks_done;

    logic       observed_pll_locked;


    // ========================================================
    // RESET STATE
    // ========================================================

    bit reset_active;


    // ========================================================
    // REFERENCE MEMORY
    // ========================================================

    logic [31:0] mem_shadow [0:MEM_DEPTH-1];
    bit          mem_valid  [0:MEM_DEPTH-1];


    // ========================================================
    // AES OPERATION SNAPSHOT
    // ========================================================

    bit [127:0]  active_key;
    bit [127:0]  active_iv;
    bit [63:0]   active_counter;
    bit [2:0]    active_mode;
    bit          active_decrypt;
    int unsigned active_num_blocks;


    // ========================================================
    // AES OPERATION DATA
    // ========================================================

    bit [127:0] input_blocks[];
    bit [127:0] output_blocks[];

    bit operation_pending;
    bit prediction_valid;


    // ========================================================
    // STATISTICS
    // ========================================================

    int unsigned operations_started;
    int unsigned operations_completed;
    int unsigned operations_aborted;
    int unsigned operations_failed;
    int unsigned operations_unverified;


    // ========================================================
    // CONSTRUCTOR
    // ========================================================

    function new(string name, uvm_component parent);

        super.new(name, parent);

        spi_imp = new("spi_imp", this);
        mem_imp = new("mem_imp", this);
        rst_imp = new("rst_imp", this);

        expected_ap = new("expected_ap", this);

    endfunction : new


    // ========================================================
    // BUILD PHASE
    // ========================================================

    virtual function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        foreach (mem_valid[i]) begin

            mem_valid[i]  = 1'b0;
            mem_shadow[i] = 'x;

        end

        reset_model();

    endfunction : build_phase


    // ========================================================
    // SPI TRANSACTIONS
    // ========================================================

    virtual function void write_spi(spi_item item);

        if (item == null)
            return;

        if (reset_active)
            return;

        case (item.is_read)

            spi_item::SPI_WRITE: begin
                process_spi_write(item);
            end

            spi_item::SPI_READ: begin
                process_spi_read(item);
            end

            default: begin

                `uvm_warning("REF_MOD",
                    "Unknown SPI operation")

            end

        endcase

    endfunction : write_spi


    // ========================================================
    // SPI WRITE PROCESSING
    // ========================================================

    virtual function void process_spi_write(spi_item item);

        bit [31:0] data;

        data = item.write_data;

        case (item.addr)

            // AES key registers
            spi_item::REG_KEY0: key[127:96] = data;
            spi_item::REG_KEY1: key[95:64]  = data;
            spi_item::REG_KEY2: key[63:32]  = data;
            spi_item::REG_KEY3: key[31:0]   = data;


            // Initialization vector registers
            spi_item::REG_IV0: iv[127:96] = data;
            spi_item::REG_IV1: iv[95:64]  = data;
            spi_item::REG_IV2: iv[63:32]  = data;
            spi_item::REG_IV3: iv[31:0]   = data;


            // Counter registers
            spi_item::REG_COUNTER_HI:
                counter[63:32] = data;

            spi_item::REG_COUNTER_LO:
                counter[31:0] = data;


            // Number of AES blocks
            spi_item::REG_NUM_BLOCKS: begin

                num_blocks = data;

            end


            // AES control register
            spi_item::REG_AES_CONTROL: begin

                mode    = data[4:2];
                decrypt = data[1];

                if (data[0]) begin

                    `uvm_info("REF_MOD",
                        "AES START requested",
                        UVM_MEDIUM)

                    start_operation();

                end

            end


            // System control register
            spi_item::REG_SYSTEM_CONTROL: begin

                mem_sel_aes = data[0];
                pll_enable  = data[1];
                pll_div_sel = data[3:2];

                if (!pll_enable) begin

                    pll_locked          = 1'b0;
                    observed_pll_locked = 1'b0;

                end

                `uvm_info("REF_MOD",
                    $sformatf(
                        "SYSTEM CONTROL: mem_sel_aes=%0b pll_enable=%0b pll_div_sel=%0b",
                        mem_sel_aes,
                        pll_enable,
                        pll_div_sel),
                    UVM_MEDIUM)

            end


            default: begin

                // Ignore other register writes

            end

        endcase

        `uvm_info("REF_MOD",
            $sformatf(
                "SPI WRITE: addr=0x%02h data=0x%08h",
                item.addr,
                data),
            UVM_HIGH)

    endfunction : process_spi_write


    // ========================================================
    // SPI READ PROCESSING
    // ========================================================

    virtual function void process_spi_read(spi_item item);

        logic [31:0] data;

        data = item.read_data;

        case (item.addr)

            // AES status register
            spi_item::REG_AES_STATUS: begin

                observed_busy        = data[0];
                observed_done        = data[1];
                observed_error       = data[2];
                observed_blocks_done = data[11:3];

                `uvm_info("REF_MOD",
                    $sformatf(
                        "AES STATUS: busy=%0b done=%0b error=%0b blocks_done=%0d",
                        observed_busy,
                        observed_done,
                        observed_error,
                        observed_blocks_done),
                    UVM_MEDIUM)

                if ($isunknown(data[11:0])) begin

                    `uvm_error("REF_MOD",
                        "Unknown bits in AES STATUS")

                    return;

                end

                if (operation_pending) begin

                    if (observed_error === 1'b1 ||
                        observed_done  === 1'b1) begin

                        complete_operation();

                    end

                end

            end


            // System status register
            spi_item::REG_SYSTEM_STATUS: begin

                observed_pll_locked = data[0];

                `uvm_info("REF_MOD",
                    $sformatf(
                        "PLL LOCKED: %0b",
                        observed_pll_locked),
                    UVM_MEDIUM)

            end


            // System control register
            spi_item::REG_SYSTEM_CONTROL: begin

                if (data[3:0] !==
                    {pll_div_sel, pll_enable, mem_sel_aes}) begin

                    `uvm_error("REF_MOD",
                        $sformatf(
                            "SYSTEM CONTROL mismatch: expected=%04b actual=%04b",
                            {pll_div_sel, pll_enable, mem_sel_aes},
                            data[3:0]))

                end

            end


            default: begin

                // Other register reads

            end

        endcase

    endfunction : process_spi_read


    // ========================================================
    // MEMORY TRANSACTIONS
    // ========================================================

    virtual function void write_mem(mem_item item);

        if (item == null)
            return;

        if (reset_active)
            return;

        if (item.addr >= MEM_DEPTH) begin

            `uvm_error("REF_MOD",
                $sformatf(
                    "Invalid memory address: %0d",
                    item.addr))

            return;

        end

        // Ignore external accesses during AES ownership
        if (mem_sel_aes)
            return;

        // Update reference memory on external writes
        if (item.wr_en) begin

            mem_shadow[item.addr] = item.data;

            mem_valid[item.addr] =
                !$isunknown(item.data);

            `uvm_info("REF_MOD",
                $sformatf(
                    "MEM WRITE: addr=%0d data=%08h",
                    item.addr,
                    item.data),
                UVM_HIGH)

        end

        // Publish expected data on external reads
        else begin

            if (mem_valid[item.addr]) begin

                publish_expected(item.addr);

            end

            else begin

                `uvm_warning("REF_MOD",
                    $sformatf(
                        "Read from unknown reference address: %0d",
                        item.addr))

            end

        end

    endfunction : write_mem


    // ========================================================
    // RESET TRANSACTIONS
    // ========================================================

    virtual function void write_rst(rst_item item);

        if (item == null)
            return;

        // Active-low reset assertion
        if (item.is_high == 1'b0) begin

            if (!reset_active) begin

                reset_active = 1'b1;

                `uvm_info("REF_MOD",
                    "Reset asserted",
                    UVM_MEDIUM)

                reset_model();

            end

        end

        // Reset deassertion
        else begin

            reset_active = 1'b0;

            `uvm_info("REF_MOD",
                "Reset deasserted",
                UVM_MEDIUM)

        end

    endfunction : write_rst


    // ========================================================
    // RESET MODEL
    // ========================================================

    virtual function void reset_model();

        // Abort any pending operation
        if (operation_pending) begin

            operations_aborted++;

            // Partially processed memory may be unknown
            invalidate_active_memory();

            `uvm_info("REF_MOD",
                "Pending AES operation aborted by reset",
                UVM_MEDIUM)

        end


        // Reset AES configuration registers
        key        = '0;
        iv         = '0;
        counter    = '0;
        mode       = '0;
        decrypt    = '0;
        num_blocks = '0;


        // Reset system configuration
        mem_sel_aes = 1'b0;
        pll_enable  = 1'b0;
        pll_locked  = 1'b0;
        pll_div_sel = '0;


        // Reset expected status
        busy        = 1'b0;
        done        = 1'b0;
        error       = 1'b0;
        blocks_done = '0;


        // Reset observed status
        observed_busy        = 'x;
        observed_done        = 'x;
        observed_error       = 'x;
        observed_blocks_done = 'x;
        observed_pll_locked  = 'x;


        // Reset operation snapshot
        active_key        = '0;
        active_iv         = '0;
        active_counter    = '0;
        active_mode       = '0;
        active_decrypt    = '0;
        active_num_blocks = '0;


        // Clear pending operation data
        operation_pending = 1'b0;
        prediction_valid  = 1'b0;

        input_blocks.delete();
        output_blocks.delete();

        // Physical memory is not cleared by reset

    endfunction : reset_model


    // ========================================================
    // INVALIDATE ACTIVE MEMORY
    // ========================================================

    virtual function void invalidate_active_memory();

        int unsigned total_words;

        total_words = 0;

        if (active_num_blocks <= MAX_BLOCKS)
            total_words = active_num_blocks * WORDS_PER_BLOCK;

        for (int i = 0; i < total_words; i++) begin

            mem_valid[i]  = 1'b0;
            mem_shadow[i] = 'x;

        end

    endfunction : invalidate_active_memory


    // ========================================================
    // START AES OPERATION
    // ========================================================

    virtual function void start_operation();

        if (reset_active)
            return;

        if (operation_pending) begin

            `uvm_warning("REF_MOD",
                "START requested while operation is pending")

            return;

        end

        // Check system configuration
        if (!pll_enable ||
            observed_pll_locked !== 1'b1 ||
            !mem_sel_aes) begin

            `uvm_warning("REF_MOD",
                "START requested without valid system configuration")

            return;

        end


        // Capture configuration snapshot
        active_key        = key;
        active_iv         = iv;
        active_counter    = counter;
        active_mode       = mode;
        active_decrypt    = decrypt;
        active_num_blocks = num_blocks;


        // Initialize operation state
        busy              = 1'b1;
        done              = 1'b0;
        error             = 1'b0;
        blocks_done       = '0;
        operation_pending = 1'b1;
        prediction_valid  = 1'b0;

        operations_started++;

        input_blocks.delete();
        output_blocks.delete();

        print_aes_config();


        // Validate AES mode
        if (active_mode > AES_CTR) begin

            error = 1'b1;

            `uvm_info("REF_MOD",
                "Invalid AES mode: expecting DUT error",
                UVM_MEDIUM)

            return;

        end


        // Validate number of blocks
        if (active_num_blocks == 0 ||
            active_num_blocks > MAX_BLOCKS) begin

            error = 1'b1;

            `uvm_info("REF_MOD",
                "Invalid block count: expecting DUT error",
                UVM_MEDIUM)

            return;

        end


        // Capture input data from reference memory
        if (!capture_input_blocks()) begin

            `uvm_error("REF_MOD",
                "Unable to predict AES operation: unknown input memory")

            return;

        end


        // Generate expected AES results
        process_aes();

        prediction_valid = 1'b1;

        `uvm_info("REF_MOD",
            $sformatf(
                "Generated %0d expected AES blocks",
                active_num_blocks),
            UVM_MEDIUM)

    endfunction : start_operation


    // ========================================================
    // CAPTURE INPUT BLOCKS
    // ========================================================

    virtual function bit capture_input_blocks();

        int unsigned addr;

        input_blocks = new[active_num_blocks];

        for (int i = 0; i < active_num_blocks; i++) begin

            for (int j = 0; j < WORDS_PER_BLOCK; j++) begin

                addr = i * WORDS_PER_BLOCK + j;

                if (!mem_valid[addr]) begin

                    `uvm_warning("REF_MOD",
                        $sformatf(
                            "Invalid input memory: addr=%0d",
                            addr))

                    input_blocks.delete();

                    return 1'b0;

                end

                // MSW-first word ordering
                input_blocks[i][127-(j*32) -: 32] =
                    mem_shadow[addr];

            end

            `uvm_info("REF_MOD",
                $sformatf(
                    "INPUT BLOCK[%0d] = %032h",
                    i,
                    input_blocks[i]),
                UVM_HIGH)

        end

        return 1'b1;

    endfunction : capture_input_blocks


    // ========================================================
    // AES MULTIBLOCK PROCESSING
    // ========================================================

    virtual function void process_aes();

        bit [127:0] chaining_state;
        bit [127:0] dpi_iv;
        bit [127:0] block_in;
        bit [127:0] block_out;

        bit [63:0] current_counter;


        // Initialize operation state
        chaining_state  = active_iv;
        current_counter = active_counter;

        output_blocks = new[active_num_blocks];


        // Process each AES block
        for (int i = 0; i < active_num_blocks; i++) begin

            block_in = input_blocks[i];
            dpi_iv   = chaining_state;


            // CTR input generation
            if (active_mode == AES_CTR) begin

                dpi_iv = active_iv ^
                         {64'b0, current_counter};

            end


            // AES processing through DPI-C
            c_aes_process(
                active_key,
                dpi_iv,
                block_in,
                block_out,
                int'(active_mode),
                int'(active_decrypt)
            );


            // Store expected result
            output_blocks[i] = block_out;


            // Update chaining state
            case (active_mode)

                AES_ECB: begin

                    // No chaining required

                end


                AES_CBC: begin

                    if (active_decrypt)
                        chaining_state = block_in;
                    else
                        chaining_state = block_out;

                end


                AES_PCBC: begin

                    chaining_state =
                        block_in ^ block_out;

                end


                AES_CFB: begin

                    if (active_decrypt)
                        chaining_state = block_in;
                    else
                        chaining_state = block_out;

                end


                AES_OFB: begin

                    chaining_state =
                        block_in ^ block_out;

                end


                AES_CTR: begin

                    current_counter++;

                end


                default: begin

                    `uvm_fatal("REF_MOD",
                        "Unsupported AES mode")

                end

            endcase


            `uvm_info("REF_MOD",
                $sformatf(
                    "AES BLOCK[%0d]: input=%032h expected=%032h",
                    i,
                    block_in,
                    block_out),
                UVM_HIGH)

        end

    endfunction : process_aes


    // ========================================================
    // COMPLETE AES OPERATION
    // ========================================================

    virtual function void complete_operation();

        if (!operation_pending)
            return;


        // Check expected error response
        if (error) begin

            if (observed_error !== 1'b1) begin

                operations_failed++;

                `uvm_error("REF_MOD",
                    "Expected AES ERROR was not asserted")

                // Unexpected processing may modify memory
                invalidate_active_memory();

            end

            else begin

                operations_completed++;

                `uvm_info("REF_MOD",
                    "Expected AES error observed",
                    UVM_MEDIUM)

            end

        end


        // Unexpected DUT error
        else if (observed_error === 1'b1) begin

            operations_failed++;

            `uvm_error("REF_MOD",
                "Unexpected DUT AES error")

            invalidate_active_memory();

        end


        // Normal operation completion
        else if (observed_done === 1'b1) begin

            if (observed_busy !== 1'b0 ||
                observed_blocks_done !==
                active_num_blocks[8:0]) begin

                operations_failed++;

                `uvm_error("REF_MOD",
                    $sformatf(
                        "Invalid completion status: busy=%0b expected_blocks=%0d actual_blocks=%0d",
                        observed_busy,
                        active_num_blocks,
                        observed_blocks_done))

                invalidate_active_memory();

            end

            else if (!prediction_valid) begin

                operations_unverified++;

                invalidate_active_memory();

                `uvm_error("REF_MOD",
                    "AES completed without a valid prediction")

            end

            else begin

                // Commit expected results to reference memory
                commit_output_blocks();

                done        = 1'b1;
                blocks_done = active_num_blocks[8:0];

                operations_completed++;

                `uvm_info("REF_MOD",
                    $sformatf(
                        "AES operation completed: %0d blocks",
                        active_num_blocks),
                    UVM_MEDIUM)

            end

        end


        // Clear operation state
        busy              = 1'b0;
        operation_pending = 1'b0;
        prediction_valid  = 1'b0;

        input_blocks.delete();
        output_blocks.delete();

    endfunction : complete_operation


    // ========================================================
    // COMMIT OUTPUT BLOCKS
    // ========================================================

    virtual function void commit_output_blocks();

        int unsigned addr;

        for (int i = 0; i < active_num_blocks; i++) begin

            for (int j = 0; j < WORDS_PER_BLOCK; j++) begin

                addr = i * WORDS_PER_BLOCK + j;

                mem_shadow[addr] =
                    output_blocks[i][127-(j*32) -: 32];

                mem_valid[addr] = 1'b1;

            end

            `uvm_info("REF_MOD",
                $sformatf(
                    "COMMITTED BLOCK[%0d] = %032h",
                    i,
                    output_blocks[i]),
                UVM_HIGH)

        end

    endfunction : commit_output_blocks


    // ========================================================
    // PUBLISH EXPECTED MEMORY DATA
    // ========================================================

    virtual function void publish_expected(
        input bit [9:0] addr
    );

        mem_item expected_item;

        if (!mem_valid[addr])
            return;

        expected_item =
            mem_item::type_id::create("expected_item");

        expected_item.addr  = addr;
        expected_item.wr_en = 1'b0;
        expected_item.data  = mem_shadow[addr];

        expected_ap.write(expected_item);

        `uvm_info("REF_MOD",
            $sformatf(
                "EXPECTED MEM READ: addr=%0d data=%08h",
                addr,
                expected_item.data),
            UVM_HIGH)

    endfunction : publish_expected


    // ========================================================
    // DEBUG FUNCTIONS
    // ========================================================

    virtual function void print_aes_config();

        `uvm_info("REF_MOD",
            $sformatf(
                "\nAES CONFIGURATION\nKEY        = %032h\nIV         = %032h\nCOUNTER    = %016h\nMODE       = %03b\nDECRYPT    = %0b\nNUM_BLOCKS = %0d",
                active_key,
                active_iv,
                active_counter,
                active_mode,
                active_decrypt,
                active_num_blocks),
            UVM_MEDIUM)

    endfunction : print_aes_config


    // ========================================================
    // CHECK PHASE
    // ========================================================

    virtual function void check_phase(uvm_phase phase);

        super.check_phase(phase);

        if (operation_pending) begin

            `uvm_error("REF_MOD",
                "Simulation ended with a pending AES operation")

        end

    endfunction : check_phase


    // ========================================================
    // REPORT PHASE
    // ========================================================

    virtual function void report_phase(uvm_phase phase);

        super.report_phase(phase);

        `uvm_info("REF_MOD",
            $sformatf(
                "\nREFERENCE MODEL SUMMARY\nStarted    : %0d\nCompleted  : %0d\nAborted    : %0d\nFailed     : %0d\nUnverified : %0d",
                operations_started,
                operations_completed,
                operations_aborted,
                operations_failed,
                operations_unverified),
            UVM_LOW)

    endfunction : report_phase


endclass : minisoc_ref_mod

`endif