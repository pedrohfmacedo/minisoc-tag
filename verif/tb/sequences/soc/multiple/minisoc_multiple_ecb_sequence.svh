
class minisoc_multiple_ecb_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_multiple_ecb_sequence)

    localparam int NUM_BLOCKS = 2;
    localparam bit [127:0] KEY = 128'h00000000000000000000000000000000;

    localparam bit [127:0] PLAINTEXT [NUM_BLOCKS] = '{
        128'h80000000000000000000000000000000,
        128'h00000000000000000000000000000001
    };

    localparam bit [127:0] CIPHERTEXT [NUM_BLOCKS] = '{
        128'h3ad78e726c1ec02b7ebfe92b23d9ec34,
        128'h58e2fccefa7e3061367f1d57a4e7455a
    };

    function new(string name = "minisoc_multiple_ecb_sequence");
        super.new(name);
    endfunction

    virtual task body();
        `uvm_info("MULTIPLE_ECB_SEQ", "Starting multiblock AES-128 ECB", UVM_LOW)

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
            .mode(AES_ECB),
            .decrypt(1'b0),
            .num_blocks(NUM_BLOCKS),
            .key(KEY)
        );

        // 5. Enable PLL
        enable_pll();
        wait_pll_locked();

        // 6. Transfer memory ownership
        transfer_memory_to_aes();

        // 7. Start encryption
        start_aes(AES_ECB, 1'b0);
        wait_aes_done(NUM_BLOCKS);

        // 8. Return memory ownership
        transfer_memory_to_user();

        // 9. Verify ciphertexts
        for (int i = 0; i < NUM_BLOCKS; i++)
            check_block(i, CIPHERTEXT[i]);

        // 10. Disable PLL
        disable_pll();

        `uvm_info("MULTIPLE_ECB_SEQ", "Multiblock AES-128 ECB completed", UVM_LOW)
    endtask

endclass
