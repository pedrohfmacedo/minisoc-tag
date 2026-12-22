class minisoc_random_ecb_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_random_ecb_sequence)

    rand int unsigned num_blocks;
    rand bit [127:0] key;
    rand bit [127:0] data[];
    rand bit decrypt;

    constraint c_num_blocks {
        num_blocks inside {[1:256]};
    }

    constraint c_data {
        data.size() == num_blocks;
    }

    function new(string name = "minisoc_random_ecb_sequence");
        super.new(name);
    endfunction

    virtual task body();
        `uvm_info("RANDOM_ECB_SEQ", "Starting random AES-128 ECB", UVM_LOW)

        // 1. Randomize parameters
        if (!this.randomize())
            `uvm_fatal("RANDOM_ECB_SEQ", "Randomization failed")

        `uvm_info("RANDOM_ECB_SEQ",
            $sformatf("NUM_BLOCKS = %0d, KEY = %032h, DECRYPT = %0b",
                      num_blocks, key, decrypt), UVM_LOW)

        // 2. Configure reference clock
        init_clock();

        // 3. Apply reset
        apply_reset();

        // 4. Load random data
        for (int i = 0; i < num_blocks; i++)
            write_block(i, data[i]);

        // 5. Configure AES
        configure_aes(
            .mode(AES_ECB),
            .decrypt(decrypt),
            .num_blocks(num_blocks),
            .key(key)
        );

        // 6. Enable PLL
        enable_pll();
        wait_pll_locked();

        // 7. Transfer memory ownership
        transfer_memory_to_aes();

        // 8. Start AES operation
        start_aes(AES_ECB, decrypt);
        wait_aes_done(num_blocks);

        // 9. Return memory ownership
        transfer_memory_to_user();

        // 10. Disable PLL
        disable_pll();

        `uvm_info("RANDOM_ECB_SEQ", "Random AES-128 ECB completed", UVM_LOW)
    endtask

endclass

// class minisoc_random_ecb_sequence extends minisoc_aes_base_sequence;
//     `uvm_object_utils(minisoc_random_ecb_sequence)

//     function new(string name = "minisoc_random_ecb_sequence");
//         super.new(name);
//     endfunction

//     virtual task body();
//         int unsigned num_blocks;
//         bit [127:0] key;
//         bit [127:0] plaintext [0:255];
//         bit [127:0] ciphertext [0:255];

//         if (!std::randomize(num_blocks, key) with {
//             num_blocks inside {[1:16]};
//         })
//             `uvm_fatal("RANDOM_ECB_SEQ", "Failed to randomize ECB inputs")

//         for (int i = 0; i < num_blocks; i++)
//             if (!std::randomize(plaintext[i]))
//                 `uvm_fatal("RANDOM_ECB_SEQ", "Failed to randomize plaintext")

//         init_clock();
//         apply_reset();

//         for (int i = 0; i < num_blocks; i++)
//             write_block(i, plaintext[i]);
//         for (int i = 0; i < num_blocks; i++)
//             check_block(i, plaintext[i]);

//         configure_aes(.mode(AES_ECB), .decrypt(1'b0),
//             .num_blocks(num_blocks), .key(key));
//         enable_pll();
//         wait_pll_locked();
//         transfer_memory_to_aes();
//         start_aes(AES_ECB, 1'b0);
//         wait_aes_done(num_blocks);
//         transfer_memory_to_user();

//         for (int i = 0; i < num_blocks; i++)
//             read_block(i, ciphertext[i]);

//         for (int i = 0; i < num_blocks; i++)
//             write_block(i, ciphertext[i]);
//         configure_aes(.mode(AES_ECB), .decrypt(1'b1),
//             .num_blocks(num_blocks), .key(key));
//         transfer_memory_to_aes();
//         start_aes(AES_ECB, 1'b1);
//         wait_aes_done(num_blocks);
//         transfer_memory_to_user();

//         for (int i = 0; i < num_blocks; i++)
//             check_block(i, plaintext[i]);
//         disable_pll();
//     endtask
// endclass
