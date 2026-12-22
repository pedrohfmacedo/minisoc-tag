
class minisoc_multiple_ctr_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_multiple_ctr_sequence)

    localparam int NUM_BLOCKS = 7;
    localparam bit [127:0] KEY = 128'h00000000000000000000000000000000;
    localparam bit [127:0] IV  = 128'h80000000000000000000000000000000;
    localparam bit [63:0] COUNTER = 64'h0000000000000001;

    localparam bit [127:0] PLAINTEXT [NUM_BLOCKS] = '{
        128'h80000000000000000000000000000000,
        128'h00000000000000000000000000000001,
        128'h80000000000000000000000000000000,
        128'h00000000000000000000000000000003,
        128'h80000000000000000000000000000000,
        128'h00000000000000000000000000000005,
        128'h80000000000000000000000000000000
    };

    localparam bit [127:0] CIPHERTEXT [NUM_BLOCKS] = '{
        128'h3805ab42264699898fa433fc0ecf449b,
        128'h62640ca2b864f55973b5947f48e221e2,
        128'hd8dd4bc19960e879290442347976c8fe,
        128'habc2346def5ea21d5c526938f55a7cea,
        128'hcda1004e8def3984cec3893c51e28591,
        128'hfcc603ff078e77a6e03d07f8be61ea69,
        128'hda0e01ac1d94aab1ba0fba5f1310a351
    };

    function new(string name = "minisoc_multiple_ctr_sequence");
        super.new(name);
    endfunction

    virtual task body();
        `uvm_info("MULTIPLE_CTR_SEQ", "Starting multiblock AES-128 CTR", UVM_LOW)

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
            .mode(AES_CTR),
            .decrypt(1'b0),
            .num_blocks(NUM_BLOCKS),
            .key(KEY),
            .iv(IV),
            .counter(COUNTER)
        );

        // 5. Enable PLL
        enable_pll();
        wait_pll_locked();

        // 6. Transfer memory ownership
        transfer_memory_to_aes();

        // 7. Start encryption
        start_aes(AES_CTR, 1'b0);
        wait_aes_done(NUM_BLOCKS);

        // 8. Return memory ownership
        transfer_memory_to_user();

        // 9. Verify ciphertexts
        for (int i = 0; i < NUM_BLOCKS; i++)
            check_block(i, CIPHERTEXT[i]);

        // 10. Disable PLL
        disable_pll();

        `uvm_info("MULTIPLE_CTR_SEQ", "Multiblock AES-128 CTR completed", UVM_LOW)
    endtask

endclass
