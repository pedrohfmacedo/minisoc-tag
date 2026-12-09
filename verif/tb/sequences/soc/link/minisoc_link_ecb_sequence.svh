class minisoc_link_ecb_sequence extends minisoc_aes_base_sequence;
    `uvm_object_utils(minisoc_link_ecb_sequence)

    localparam int unsigned NUM_LINKS = 5;
    localparam bit [127:0] KEY = 128'h2B7E151628AED2A6ABF7158809CF4F3C;
    localparam bit [127:0] PLAINTEXT = 128'h6BC1BEE22E409F96E93D7E117393172A;

    localparam bit [127:0] CIPHERTEXT_1 = 128'h3AD77BB40D7A3660A89ECAF32466EF97;
    localparam bit [127:0] CIPHERTEXT_2 = 128'h2249A2638C6F1C755A84F9681A9F08C1;
    localparam bit [127:0] CIPHERTEXT_3 = 128'h6ED7B6468B81D8AE30DD57D3E529FB2B;
    localparam bit [127:0] CIPHERTEXT_4 = 128'h367B2A5239D85CF6B3446CBC166ED28C;
    localparam bit [127:0] CIPHERTEXT_5 = 128'h01EC9A58CA546904EF22240CF3AB5F06;

    function new(string name = "minisoc_link_ecb_sequence");
        super.new(name);
    endfunction

    virtual task body();
        `uvm_info("ECB_LINK", "Starting five linked ECB operations", UVM_LOW)

        init_clock();
        apply_reset();

        write_block(0, PLAINTEXT);
        check_block(0, PLAINTEXT);

        configure_aes(
            .mode(AES_ECB),
            .decrypt(1'b0),
            .num_blocks(1),
            .key(KEY)
        );

        enable_pll();
        wait_pll_locked();

        for (int unsigned link_index = 0; link_index < NUM_LINKS; link_index++) begin
            transfer_memory_to_aes();
            start_aes(AES_ECB, 1'b0);
            wait_aes_done(1);
            transfer_memory_to_user();

            case (link_index)
                0: check_block(0, CIPHERTEXT_1);
                1: check_block(0, CIPHERTEXT_2);
                2: check_block(0, CIPHERTEXT_3);
                3: check_block(0, CIPHERTEXT_4);
                4: check_block(0, CIPHERTEXT_5);
            endcase
        end

        disable_pll();
        `uvm_info("ECB_LINK", "Five linked ECB operations completed", UVM_LOW)
    endtask
endclass