
class minisoc_multiple_cfb_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_multiple_cfb_sequence)

    localparam int NUM_BLOCKS = 5;
    localparam bit [127:0] KEY = 128'h00000000000000000000000000000000;
    localparam bit [127:0] IV  = 128'h80000000000000000000000000000000;

    localparam bit [127:0] PLAINTEXT [NUM_BLOCKS] = '{
        128'h80000000000000000000000000000000,
        128'h00000000000000000000000000000001,
        128'h80000000000000000000000000000000,
        128'h00000000000000000000000000000003,
        128'h80000000000000000000000000000000
    };

    localparam bit [127:0] CIPHERTEXT [NUM_BLOCKS] = '{
        128'hbad78e726c1ec02b7ebfe92b23d9ec34,
        128'h7b118e67932441fe03bedadec7d946cb,
        128'h17d5db35889ee6ee2080b69429a77d50,
        128'h4f93b0faf15e3b9e9bcd0cd7286f9a79,
        128'heee1aa363d87fe1cf58a86df5c9e6819
    };

    function new(string name = "minisoc_multiple_cfb_sequence");
        super.new(name);
    endfunction

    virtual task body();
        `uvm_info("MULTIPLE_CFB_SEQ", "Starting multiblock AES-128 CFB", UVM_LOW)

        // 1. Configure reference clock
        init_clock();

        // 2. Apply reset
        apply_reset();

        // 3. Load and verify plaintexts
        for (int i = 0; i < NUM_BLOCKS; i++)
            write_block(i, PLAINTEXT[i]);

        for (int i = 0; i < NUM_BLOCKS; i++)
            check_block(i, PLAINTEXT[i]);

        // 4. Configure AES
        configure_aes(
            .mode(AES_CFB),
            .decrypt(1'b0),
            .num_blocks(NUM_BLOCKS),
            .key(KEY),
            .iv(IV)
        );

        // 5. Enable PLL
        enable_pll();
        wait_pll_locked();

        // 6. Transfer memory ownership
        transfer_memory_to_aes();

        // 7. Start encryption
        start_aes(AES_CFB, 1'b0);
        wait_aes_done(NUM_BLOCKS);

        // 8. Return memory ownership
        transfer_memory_to_user();

        // 9. Verify ciphertexts
        for (int i = 0; i < NUM_BLOCKS; i++)
            check_block(i, CIPHERTEXT[i]);

        // 10. Disable PLL
        disable_pll();

        `uvm_info("MULTIPLE_CFB_SEQ", "Multiblock AES-128 CFB completed", UVM_LOW)
    endtask

endclass
