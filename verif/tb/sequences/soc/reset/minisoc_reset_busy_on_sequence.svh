class minisoc_reset_busy_on_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_reset_busy_on_sequence)

    int unsigned num_operations = 10;

    rand bit [2:0] mode;
    rand int unsigned num_blocks;
    rand bit [127:0] key;
    rand bit [127:0] iv;
    rand bit [63:0] counter;
    rand bit [127:0] data[];
    rand bit decrypt;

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

    constraint c_num_blocks {
        num_blocks inside {[64:256]};
    }

    constraint c_data {
        data.size() == num_blocks;
    }

    function new(string name = "minisoc_reset_busy_on_sequence");
        super.new(name);
    endfunction

    virtual task body();

        `uvm_info("RESET_BUSY_ON_SEQ",
                  "Starting AES reset during BUSY sequence", UVM_LOW)

        // 1. Configure reference clock
        init_clock();

        // 2. Apply initial reset
        apply_reset();

        // 3. Execute random AES operations
        for (int op = 0; op < num_operations; op++) begin

            // 3.1 Randomize parameters
            if (!this.randomize())
                `uvm_fatal("RESET_BUSY_ON_SEQ", "Randomization failed")

            `uvm_info("RESET_BUSY_ON_SEQ",
                $sformatf(
                    "OPERATION = %0d/%0d, MODE = %03b, NUM_BLOCKS = %0d, DECRYPT = %0b",
                    op + 1,
                    num_operations,
                    mode,
                    num_blocks,
                    decrypt
                ), UVM_LOW)

            // 3.2 Load random data
            for (int i = 0; i < num_blocks; i++)
                write_block(i, data[i]);

            // 3.3 Configure AES
            configure_aes(
                .mode(mode),
                .decrypt(decrypt),
                .num_blocks(num_blocks),
                .key(key),
                .iv(iv),
                .counter(counter)
            );

            // 3.4 Enable PLL
            enable_pll();
            wait_pll_locked();

            // 3.5 Transfer memory ownership
            transfer_memory_to_aes();

            // 3.6 Start AES operation
            start_aes(mode, decrypt);

            // 3.7 Wait until AES is processing
            wait_aes_busy();

            // 3.8 Apply reset during BUSY
            `uvm_info("RESET_BUSY_ON_SEQ",
                      "Applying reset during AES processing", UVM_LOW)

            apply_reset();

            `uvm_info("RESET_BUSY_ON_SEQ",
                $sformatf("Reset operation %0d completed", op + 1),
                UVM_LOW)

        end

        `uvm_info("RESET_BUSY_ON_SEQ",
                  "AES reset during BUSY sequence completed", UVM_LOW)

    endtask

endclass