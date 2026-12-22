class minisoc_ctr_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_ctr_sequence)

    localparam bit [127:0] KEY = 128'h00000000000000000000000000000000;
    localparam bit [127:0] PLAINTEXT = 128'h80000000000000000000000000000000;
    localparam bit [127:0] IV = 128'h80000000000000000000000000000000;
    localparam bit [63:0] COUNTER = 64'h0000000000000001;
    localparam bit [127:0] CIPHERTEXT = 128'h3805ab42264699898fa433fc0ecf449b;

    function new(string name = "minisoc_ctr_sequence");
        super.new(name);
    endfunction

    virtual task body();
        `uvm_info("CTR_SEQ", "Starting AES-128 CTR", UVM_LOW)

        // 1. Configure reference clock
        init_clock();

        // 2. Apply reset
        apply_reset();

        // 3. Load and verify plaintext
        write_block(0, PLAINTEXT);
        check_block(0, PLAINTEXT);

        // 4. Configure AES
        configure_aes(
            .mode(AES_CTR),
            .decrypt(1'b0),
            .num_blocks(1),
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
        wait_aes_done(1);

        // 8. Return memory ownership
        transfer_memory_to_user();

        // 9. Verify ciphertext
        check_block(0, CIPHERTEXT);

        // 10. Disable PLL
        disable_pll();

        `uvm_info("CTR_SEQ", "AES-128 CTR completed", UVM_LOW)

    endtask

endclass
