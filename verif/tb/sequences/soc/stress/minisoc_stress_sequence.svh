class minisoc_stress_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_stress_sequence)

    int unsigned num_operations = 100;

    rand bit [2:0] mode;
    rand int unsigned num_blocks;
    rand bit [127:0] key;
    rand bit [127:0] iv;
    rand bit [63:0] counter;
    rand bit [127:0] data[];
    rand bit decrypt;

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

    constraint c_num_blocks {
        num_blocks inside {[1:256]};
    }

    constraint c_data {
        data.size() == num_blocks;
    }

    function new(string name = "minisoc_stress_sequence");
        super.new(name);
    endfunction

    virtual task body();

        `uvm_info("STRESS_SEQ", "Starting AES-128 stress sequence", UVM_LOW)

        // 1. Configure reference clock
        init_clock();

        // 2. Apply reset
        apply_reset();

        // 3. Enable PLL
        enable_pll();
        wait_pll_locked();

        // 4. Execute random AES operations
        for (int op = 0; op < num_operations; op++) begin

            // 4.1 Randomize parameters
            if (!this.randomize())
                `uvm_fatal("STRESS_SEQ", "Randomization failed")

            `uvm_info("STRESS_SEQ",
                $sformatf(
                    "OPERATION = %0d/%0d, MODE = %03b, NUM_BLOCKS = %0d, DECRYPT = %0b",
                    op + 1,
                    num_operations,
                    mode,
                    num_blocks,
                    decrypt
                ), UVM_LOW)

            `uvm_info("STRESS_SEQ",
                $sformatf(
                    "KEY = %032h, IV = %032h, COUNTER = %016h",
                    key,
                    iv,
                    counter
                ), UVM_LOW)

            // 4.2 Load random data
            for (int i = 0; i < num_blocks; i++)
                write_block(i, data[i]);

            // 4.3 Configure AES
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

            `uvm_info("STRESS_SEQ",
                $sformatf("Operation %0d completed", op + 1),
                UVM_LOW)

        end

        // 5. Disable PLL
        disable_pll();

        `uvm_info("STRESS_SEQ", "AES-128 stress sequence completed", UVM_LOW)

    endtask

endclass