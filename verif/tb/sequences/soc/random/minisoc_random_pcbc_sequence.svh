class minisoc_random_pcbc_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_random_pcbc_sequence)

    function new(string name = "minisoc_random_pcbc_sequence");
        super.new(name);
    endfunction

    virtual task body();
        int unsigned num_blocks;
        bit [127:0] key, iv;
        bit [127:0] plaintext [0:255];
        bit [127:0] ciphertext [0:255];

        if (!std::randomize(num_blocks, key, iv) with {
            num_blocks inside {[1:16]};
        })
            `uvm_fatal("RANDOM_PCBC_SEQ", "Failed to randomize PCBC inputs")
        for (int i = 0; i < num_blocks; i++)
            if (!std::randomize(plaintext[i]))
                `uvm_fatal("RANDOM_PCBC_SEQ", "Failed to randomize plaintext")

        init_clock();
        apply_reset();
        for (int i = 0; i < num_blocks; i++)
            write_block(i, plaintext[i]);
        for (int i = 0; i < num_blocks; i++)
            check_block(i, plaintext[i]);

        configure_aes(.mode(AES_PCBC), .decrypt(1'b0),
            .num_blocks(num_blocks), .key(key), .iv(iv));
        enable_pll();
        wait_pll_locked();
        transfer_memory_to_aes();
        start_aes(AES_PCBC, 1'b0);
        wait_aes_done(num_blocks);
        transfer_memory_to_user();

        for (int i = 0; i < num_blocks; i++)
            read_block(i, ciphertext[i]);
        for (int i = 0; i < num_blocks; i++)
            write_block(i, ciphertext[i]);

        configure_aes(.mode(AES_PCBC), .decrypt(1'b1),
            .num_blocks(num_blocks), .key(key), .iv(iv));
        transfer_memory_to_aes();
        start_aes(AES_PCBC, 1'b1);
        wait_aes_done(num_blocks);
        transfer_memory_to_user();

        for (int i = 0; i < num_blocks; i++)
            check_block(i, plaintext[i]);
        disable_pll();
    endtask
endclass

// class minisoc_random_pcbc_sequence extends minisoc_aes_base_sequence;
//     `uvm_object_utils(minisoc_random_pcbc_sequence)

//     function new(string name = "minisoc_random_pcbc_sequence");
//         super.new(name);
//     endfunction

//     virtual task body();
//         int unsigned num_blocks;
//         bit [127:0] key, iv;
//         bit [127:0] plaintext [0:255];
//         bit [127:0] ciphertext [0:255];

//         if (!std::randomize(num_blocks, key, iv) with {
//             num_blocks inside {[1:16]};
//         })
//             `uvm_fatal("RANDOM_PCBC_SEQ", "Failed to randomize PCBC inputs")
//         for (int i = 0; i < num_blocks; i++)
//             if (!std::randomize(plaintext[i]))
//                 `uvm_fatal("RANDOM_PCBC_SEQ", "Failed to randomize plaintext")

//         init_clock();
//         apply_reset();
//         for (int i = 0; i < num_blocks; i++)
//             write_block(i, plaintext[i]);
//         for (int i = 0; i < num_blocks; i++)
//             check_block(i, plaintext[i]);

//         configure_aes(.mode(AES_PCBC), .decrypt(1'b0),
//             .num_blocks(num_blocks), .key(key), .iv(iv));
//         enable_pll();
//         wait_pll_locked();
//         transfer_memory_to_aes();
//         start_aes(AES_PCBC, 1'b0);
//         wait_aes_done(num_blocks);
//         transfer_memory_to_user();

//         for (int i = 0; i < num_blocks; i++)
//             read_block(i, ciphertext[i]);
//         for (int i = 0; i < num_blocks; i++)
//             write_block(i, ciphertext[i]);

//         configure_aes(.mode(AES_PCBC), .decrypt(1'b1),
//             .num_blocks(num_blocks), .key(key), .iv(iv));
//         transfer_memory_to_aes();
//         start_aes(AES_PCBC, 1'b1);
//         wait_aes_done(num_blocks);
//         transfer_memory_to_user();

//         for (int i = 0; i < num_blocks; i++)
//             check_block(i, plaintext[i]);
//         disable_pll();
//     endtask
// endclass
