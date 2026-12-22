class minisoc_multiple_ofb_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_multiple_ofb_sequence)

    localparam int NUM_BLOCKS = 6;

    localparam bit [127:0] KEY = 128'h00000000000000000000000000000000;
    localparam bit [127:0] IV  = 128'h80000000000000000000000000000000;

    localparam bit [127:0] PLAINTEXT [NUM_BLOCKS] = '{
        128'h80000000000000000000000000000000,
        128'h00000000000000000000000000000001,
        128'h80000000000000000000000000000000,
        128'h00000000000000000000000000000003,
        128'h80000000000000000000000000000000,
        128'h00000000000000000000000000000005
    };

    localparam bit [127:0] CIPHERTEXT [NUM_BLOCKS] = '{
        128'hbad78e726c1ec02b7ebfe92b23d9ec34,
        128'hba2b81f42865bb6ab6f09ea79a7bdbdc,
        128'hcd4eb722885413aeb3d32bb0cd47e1be,
        128'h8b436a74a25f1c944fe659ddfe49bfd7,
        128'h25c799a91e706c62928420a91182e191,
        128'h4630378906d78d98b441f5d75cbc9827
    };

    function new(string name = "minisoc_multiple_ofb_sequence");
        super.new(name);
    endfunction

    virtual task body();
        `uvm_info("MULTIPLE_OFB_SEQ", "Starting multiblock AES-128 OFB", UVM_LOW)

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
            .mode(AES_OFB),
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
        start_aes(AES_OFB, 1'b0);
        wait_aes_done(NUM_BLOCKS);

        // 8. Return memory ownership
        transfer_memory_to_user();

        // 9. Verify ciphertexts
        for (int i = 0; i < NUM_BLOCKS; i++)
            check_block(i, CIPHERTEXT[i]);

        // 10. Disable PLL
        disable_pll();

        `uvm_info("MULTIPLE_OFB_SEQ", "Multiblock AES-128 OFB completed", UVM_LOW)
    endtask

endclass