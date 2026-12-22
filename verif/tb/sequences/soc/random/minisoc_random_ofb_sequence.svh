class minisoc_random_ofb_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_random_ofb_sequence)

    rand int unsigned num_blocks;
    rand bit [127:0] key;
    rand bit [127:0] iv;
    rand bit [127:0] data[];
    rand bit decrypt;

    constraint c_num_blocks {
        num_blocks inside {[1:256]};
    }

    constraint c_data {
        data.size() == num_blocks;
    }

    function new(string name = "minisoc_random_ofb_sequence");
        super.new(name);
    endfunction

    virtual task body();
        `uvm_info("RANDOM_OFB_SEQ", "Starting random AES-128 OFB", UVM_LOW)

        // 1. Randomize parameters
        if (!this.randomize())
            `uvm_fatal("RANDOM_OFB_SEQ", "Randomization failed")

        `uvm_info("RANDOM_OFB_SEQ",
            $sformatf("NUM_BLOCKS = %0d, KEY = %032h, IV = %032h, DECRYPT = %0b",
                      num_blocks, key, iv, decrypt), UVM_LOW)

        // 2. Configure reference clock
        init_clock();

        // 3. Apply reset
        apply_reset();

        // 4. Load random data
        for (int i = 0; i < num_blocks; i++)
            write_block(i, data[i]);

        // 5. Configure AES
        configure_aes(
            .mode(AES_OFB),
            .decrypt(decrypt),
            .num_blocks(num_blocks),
            .key(key),
            .iv(iv)
        );

        // 6. Enable PLL
        enable_pll();
        wait_pll_locked();

        // 7. Transfer memory ownership
        transfer_memory_to_aes();

        // 8. Start AES operation
        start_aes(AES_OFB, decrypt);
        wait_aes_done(num_blocks);

        // 9. Return memory ownership
        transfer_memory_to_user();

        // 10. Disable PLL
        disable_pll();

        `uvm_info("RANDOM_OFB_SEQ", "Random AES-128 OFB completed", UVM_LOW)
    endtask

endclass