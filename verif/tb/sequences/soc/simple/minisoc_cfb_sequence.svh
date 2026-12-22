
class minisoc_cfb_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_cfb_sequence)

    localparam bit [127:0] KEY = 128'h00000000000000000000000000000000;
    localparam bit [127:0] PLAINTEXT = 128'h80000000000000000000000000000000;
    localparam bit [127:0] IV = 128'h80000000000000000000000000000000;
    localparam bit [127:0] CIPHERTEXT = 128'hbad78e726c1ec02b7ebfe92b23d9ec34;

    function new(string name = "minisoc_cfb_sequence");
        super.new(name);
    endfunction

    virtual task body();
        `uvm_info("CFB_SEQ", "Starting AES-128 CFB", UVM_LOW)

        // 1. Configure reference clock
        init_clock();

        // 2. Apply reset
        apply_reset();

        // 3. Load and verify plaintext
        write_block(0, PLAINTEXT);
        check_block(0, PLAINTEXT);

        // 4. Configure AES
        configure_aes(
            .mode(AES_CFB),
            .decrypt(1'b0),
            .num_blocks(1),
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
        wait_aes_done(1);

        // 8. Return memory ownership
        transfer_memory_to_user();

        // 9. Verify ciphertext
        check_block(0, CIPHERTEXT);

        // 10. Disable PLL
        disable_pll();

        `uvm_info("CFB_SEQ", "AES-128 CFB completed", UVM_LOW)

    endtask

endclass
