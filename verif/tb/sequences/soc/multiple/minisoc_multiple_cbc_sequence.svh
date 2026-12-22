
class minisoc_multiple_cbc_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_multiple_cbc_sequence)

    localparam int NUM_BLOCKS = 2;
    localparam bit [127:0] KEY = 128'h00000000000000000000000000000000;
    localparam bit [127:0] IV = 128'h80000000000000000000000000000000;

    localparam bit [127:0] PLAINTEXT [NUM_BLOCKS] = '{
        128'h80000000000000000000000000000000,
        128'h00000000000000000000000000000001
    };

    localparam bit [127:0] CIPHERTEXT [NUM_BLOCKS] = '{
        128'h66e94bd4ef8a2c3b884cfa59ca342b2e,
        128'h5cf1917625b1165fd0a955f5767cbea0
    };

    function new(string name = "minisoc_multiple_cbc_sequence");
        super.new(name);
    endfunction

    virtual task body();
        `uvm_info("MULTIPLE_CBC_SEQ", "Starting multiblock AES-128 CBC", UVM_LOW)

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
            .mode(AES_CBC),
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
        start_aes(AES_CBC, 1'b0);
        wait_aes_done(NUM_BLOCKS);

        // 8. Return memory ownership
        transfer_memory_to_user();

        // 9. Verify ciphertexts
        for (int i = 0; i < NUM_BLOCKS; i++)
            check_block(i, CIPHERTEXT[i]);

        // 10. Disable PLL
        disable_pll();

        `uvm_info("MULTIPLE_CBC_SEQ", "Multiblock AES-128 CBC completed", UVM_LOW)
    endtask

endclass
