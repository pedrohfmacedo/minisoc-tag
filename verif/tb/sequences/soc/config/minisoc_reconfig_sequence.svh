class minisoc_reconfig_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_reconfig_sequence)

    int unsigned num_operations = 10;

    rand bit [2:0] mode;
    rand int unsigned num_blocks;
    rand bit [127:0] key;
    rand bit [127:0] iv;
    rand bit [63:0] counter;
    rand bit [127:0] data[];
    rand bit decrypt;

    bit [2:0] prev_mode;
    int unsigned prev_num_blocks;
    bit [127:0] prev_key;
    bit [127:0] prev_iv;
    bit [63:0] prev_counter;
    bit prev_decrypt;

    bit has_previous = 0;

    // Valid AES modes
    constraint c_mode {
        mode inside {
            AES_ECB,
            AES_CBC,
            AES_PCBC,
            AES_CFB,
            AES_OFB,
            AES_CTR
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

    // Force configuration changes between operations
    constraint c_reconfig {
        if (has_previous) {
            mode       != prev_mode;
            num_blocks != prev_num_blocks;
            key        != prev_key;
            iv         != prev_iv;
            counter    != prev_counter;
            decrypt    != prev_decrypt;
        }
    }

    function new(string name = "minisoc_reconfig_sequence");
        super.new(name);
    endfunction

    virtual task body();

        `uvm_info("RECONFIG_SEQ",
                  "Starting AES reconfiguration sequence", UVM_LOW)

        has_previous = 0;

        // 1. Configure reference clock
        init_clock();

        // 2. Apply initial reset
        apply_reset();

        // 3. Enable PLL
        enable_pll();
        wait_pll_locked();

        // 4. Execute consecutive AES operations
        for (int op = 0; op < num_operations; op++) begin

            // 4.1 Randomize new configuration
            if (!this.randomize())
                `uvm_fatal("RECONFIG_SEQ", "Randomization failed")

            `uvm_info("RECONFIG_SEQ",
                $sformatf(
                    "OPERATION = %0d/%0d, MODE = %03b, NUM_BLOCKS = %0d, DECRYPT = %0b",
                    op + 1,
                    num_operations,
                    mode,
                    num_blocks,
                    decrypt
                ), UVM_LOW)

            `uvm_info("RECONFIG_SEQ",
                $sformatf(
                    "KEY = %032h, IV = %032h, COUNTER = %016h",
                    key,
                    iv,
                    counter
                ), UVM_LOW)

            // 4.2 Load new random data
            for (int i = 0; i < num_blocks; i++)
                write_block(i, data[i]);

            // 4.3 Reconfigure AES
            configure_aes(
                .mode(mode),
                .decrypt(decrypt),
                .num_blocks(num_blocks),
                .key(key),
                .iv(iv),
                .counter(counter)
            );

            // 4.4 Transfer memory ownership
            transfer_memory_to_aes();

            // 4.5 Start AES operation
            start_aes(mode, decrypt);
            wait_aes_done(num_blocks);

            // 4.6 Return memory ownership
            transfer_memory_to_user();

            // 4.7 Save current configuration
            prev_mode       = mode;
            prev_num_blocks = num_blocks;
            prev_key        = key;
            prev_iv         = iv;
            prev_counter    = counter;
            prev_decrypt    = decrypt;

            has_previous = 1'b1;

            `uvm_info("RECONFIG_SEQ",
                $sformatf("Operation %0d completed", op + 1),
                UVM_LOW)

        end

        // 5. Disable PLL
        disable_pll();

        `uvm_info("RECONFIG_SEQ",
                  "AES reconfiguration sequence completed", UVM_LOW)

    endtask

endclass