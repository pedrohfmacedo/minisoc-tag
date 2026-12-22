class minisoc_random_full_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_random_full_sequence)

    int unsigned num_operations = 100;

    // AES random parameters
    rand aes_mode_e mode;
    rand int unsigned num_blocks;
    rand bit [127:0] key;
    rand bit [127:0] iv;
    rand bit [63:0] counter;
    rand bit [127:0] data[];
    rand bit decrypt;

    // Random execution scenarios
    rand bit reset_before;
    rand bit reset_busy;
    rand bit reset_after;
    rand bit concurrent_access;

    // Internal execution state
    bit pll_enabled;

    // Valid AES modes
    constraint c_mode {
        mode dist {
            AES_ECB  := 1,
            AES_CBC  := 1,
            AES_PCBC := 1,
            AES_CFB  := 1,
            AES_OFB  := 1,
            AES_CTR  := 1
        };
    }

    // Valid number of blocks
    constraint c_num_blocks {
        num_blocks inside {[1:256]};
    }

    // Random data array size
    constraint c_data {
        data.size() == num_blocks;
    }

    // Reset distribution
    constraint c_reset {
        reset_before dist {0 := 80, 1 := 20};
        reset_busy   dist {0 := 80, 1 := 20};
        reset_after  dist {0 := 80, 1 := 20};

        // An interrupted operation does not reach DONE
        if (reset_busy)
            reset_after == 0;
    }

    // Increase processing time for BUSY reset
    constraint c_busy_blocks {
        if (reset_busy)
            num_blocks inside {[128:256]};
    }

    // Concurrent access distribution
    constraint c_concurrent {
        concurrent_access dist {0 := 50, 1 := 50};
    }

    function new(string name = "minisoc_random_full_sequence");
        super.new(name);
    endfunction

    virtual task body();

        `uvm_info("FULL_RANDOM_SEQ",
                  "Starting AES full random sequence", UVM_LOW)

        // 1. Configure reference clock
        init_clock();

        // 2. Apply initial reset
        apply_reset();

        pll_enabled = 1'b0;

        // 3. Execute random operations
        for (int op = 0; op < num_operations; op++) begin

            // 3.1 Randomize parameters and scenarios
            if (!this.randomize())
                `uvm_fatal("FULL_RANDOM_SEQ",
                           "Randomization failed")

            `uvm_info("FULL_RANDOM_SEQ",
                $sformatf(
                    "OPERATION=%0d/%0d MODE=%03b NUM_BLOCKS=%0d DECRYPT=%0b",
                    op + 1,
                    num_operations,
                    mode,
                    num_blocks,
                    decrypt
                ), UVM_LOW)

            `uvm_info("FULL_RANDOM_SEQ",
                $sformatf(
                    "RESET_BEFORE=%0b RESET_BUSY=%0b RESET_AFTER=%0b CONCURRENT=%0b",
                    reset_before,
                    reset_busy,
                    reset_after,
                    concurrent_access
                ), UVM_LOW)

            `uvm_info("FULL_RANDOM_SEQ",
                $sformatf(
                    "KEY=%032h IV=%032h COUNTER=%016h",
                    key,
                    iv,
                    counter
                ), UVM_LOW)

            // 3.2 Optional reset before operation
            if (reset_before) begin

                `uvm_info("FULL_RANDOM_SEQ",
                          "Applying reset before operation",
                          UVM_LOW)

                apply_reset();

                pll_enabled = 1'b0;

            end

            // 3.3 Enable PLL if required
            if (!pll_enabled) begin

                enable_pll();
                wait_pll_locked();

                pll_enabled = 1'b1;

            end

            // 3.4 Load data and configure AES
            if (concurrent_access) begin

                `uvm_info("FULL_RANDOM_SEQ",
                          "Executing concurrent SPI and MEM access",
                          UVM_LOW)

                fork

                    // MEM interface
                    begin
                        for (int i = 0; i < num_blocks; i++)
                            write_block(i, data[i]);
                    end

                    // SPI interface
                    begin
                        configure_aes(
                            .mode(mode),
                            .decrypt(decrypt),
                            .num_blocks(num_blocks),
                            .key(key),
                            .iv(iv),
                            .counter(counter)
                        );
                    end

                join

            end else begin

                // Sequential memory access
                for (int i = 0; i < num_blocks; i++)
                    write_block(i, data[i]);

                // Sequential AES configuration
                configure_aes(
                    .mode(mode),
                    .decrypt(decrypt),
                    .num_blocks(num_blocks),
                    .key(key),
                    .iv(iv),
                    .counter(counter)
                );

            end

            // 3.5 Transfer memory ownership
            transfer_memory_to_aes();

            // 3.6 Start AES operation
            start_aes(mode, decrypt);

            // 3.7 Random execution scenario
            if (reset_busy) begin

                // Wait until AES is processing
                wait_aes_busy();

                `uvm_info("FULL_RANDOM_SEQ",
                          "Applying reset during AES BUSY",
                          UVM_LOW)

                // Interrupt AES processing
                apply_reset();

                pll_enabled = 1'b0;

            end else begin

                // Wait for normal AES completion
                wait_aes_done(num_blocks);

                // Return memory ownership
                transfer_memory_to_user();

                // Optional reset after completion
                if (reset_after) begin

                    `uvm_info("FULL_RANDOM_SEQ",
                              "Applying reset after AES DONE",
                              UVM_LOW)

                    apply_reset();

                    pll_enabled = 1'b0;

                end

            end

            `uvm_info("FULL_RANDOM_SEQ",
                $sformatf(
                    "Operation %0d/%0d finished",
                    op + 1,
                    num_operations
                ), UVM_LOW)

        end

        // 4. Disable PLL if enabled
        if (pll_enabled) begin

            disable_pll();

            pll_enabled = 1'b0;

        end

        `uvm_info("FULL_RANDOM_SEQ",
                  "AES full random sequence completed", UVM_LOW)

    endtask

endclass