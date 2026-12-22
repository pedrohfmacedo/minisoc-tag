class minisoc_aes_base_sequence extends minisoc_virtual_base_sequence;
    `uvm_object_utils(minisoc_aes_base_sequence)

    // AES operation modes
    typedef enum bit [2:0] {
        AES_ECB  = 3'b000,
        AES_CBC  = 3'b001,
        AES_PCBC = 3'b010,
        AES_CFB  = 3'b011,
        AES_OFB  = 3'b100,
        AES_CTR  = 3'b101
    } aes_mode_e;

    localparam int unsigned MAX_PLL_POLLS = 20;
    localparam int unsigned MAX_AES_POLLS = 100;
    time aes_done_timeout = 1ms; //feat

    // Constructor
    function new(string name = "minisoc_aes_base_sequence");
        super.new(name);
    endfunction

    virtual task body();
        if (p_sequencer == null)
            `uvm_fatal("AES_BASE", "Virtual sequencer is null")

        if (p_sequencer.clk_sqr == null ||
            p_sequencer.rst_sqr == null ||
            p_sequencer.mem_sqr == null ||
            p_sequencer.spi_sqr == null)
            `uvm_fatal("AES_BASE", "Agent sequencer is null")
    endtask

    // CLOCK
    virtual task init_clock();
        if (clk_2ghz_seq == null)
            clk_2ghz_seq = clk_2ghz_sequence::type_id::create("clk_2ghz_seq");
        clk_2ghz_seq.start(p_sequencer.clk_sqr, this);
    endtask

    // RESET
    virtual task apply_reset();
        if (rst_async_sync_seq == null)
            rst_async_sync_seq = rst_async_assert_sync_deassert_sequence::type_id::create("rst_async_sync_seq");

        if (!rst_async_sync_seq.randomize() with {
            num_pulses        == 1;
            interval_ps       == 0;
            assert_duration   == 10000;
            assert_cycles     == 0;
            deassert_duration == 0;
            deassert_cycles   == 2;
        })
            `uvm_fatal("RST_SEQ", "Randomization failed")
        rst_async_sync_seq.start(p_sequencer.rst_sqr);
        #1ps;
    endtask


    // SPI ACCESS
    virtual task spi_write(
        spi_item::spi_addr addr,
        bit [31:0] data
    );
        spi_ditl_sequence seq;
        seq = spi_ditl_sequence::type_id::create("spi_wr");
        seq.op   = spi_item::SPI_WRITE;
        seq.addr = addr;
        seq.data = data;
        seq.start(p_sequencer.spi_sqr, this);
    endtask

    virtual task spi_read(
        input  spi_item::spi_addr addr,
        output logic [31:0] data
    );
        spi_ditl_sequence seq;
        seq = spi_ditl_sequence::type_id::create("spi_rd");
        seq.op   = spi_item::SPI_READ;
        seq.addr = addr;
        seq.data = '0;
        seq.start(p_sequencer.spi_sqr, this);
        data = seq.response;
    endtask

    // MEMORY ACCESS
    virtual task mem_write(
        bit [9:0]  addr,
        bit [31:0] data
    );
        mem_ditl_sequence seq;
        seq = mem_ditl_sequence::type_id::create("mem_wr");
        seq.wr_en = 1'b1;
        seq.addr  = addr;
        seq.data  = data;
        seq.start(p_sequencer.mem_sqr);
    endtask


    virtual task mem_read(
        input  bit [9:0] addr,
        output logic [31:0] data
    );
        mem_ditl_sequence seq;
        seq = mem_ditl_sequence::type_id::create("mem_rd");
        seq.wr_en = 1'b0;
        seq.addr  = addr;
        seq.data  = '0;
        seq.start(p_sequencer.mem_sqr);
        data = seq.data;
    endtask

    // AES BLOCK ACCESS
    virtual task write_block(
        int unsigned block_index,
        bit [127:0] data
    );
        bit [9:0] base_addr;
        if (block_index >= 256)
            `uvm_fatal("AES_MEM", "Invalid block index")
        base_addr = block_index * 4;
        for (int i = 0; i < 4; i++) begin
            mem_write(
                base_addr + i,
                data[127 - (i * 32) -: 32]
            );
        end
    endtask

    //Feature
    virtual task read_block(
        input  int unsigned block_index,
        output logic [127:0] data
    );
        bit [9:0] base_addr;
        logic [31:0] word_data;
        if (block_index >= 256)
            `uvm_fatal("AES_MEM", "Invalid block index")

        base_addr = block_index * 4;

        for (int i = 0; i < 4; i++) begin
            mem_read(base_addr + i, word_data);
            data[127 - (i * 32) -: 32] = word_data;
        end
    endtask

    // AES CONFIGURATION
    //feature
    virtual task configure_key(
        bit [127:0] key
    );
        spi_write(spi_item::REG_KEY0, key[127:96]);
        spi_write(spi_item::REG_KEY1, key[95:64]);
        spi_write(spi_item::REG_KEY2, key[63:32]);
        spi_write(spi_item::REG_KEY3, key[31:0]);
    endtask

    //Feature
    virtual task configure_iv(
        bit [127:0] iv
    );
        spi_write(spi_item::REG_IV0, iv[127:96]);
        spi_write(spi_item::REG_IV1, iv[95:64]);
        spi_write(spi_item::REG_IV2, iv[63:32]);
        spi_write(spi_item::REG_IV3, iv[31:0]);
    endtask

    //Feature
    virtual task configure_counter(
        bit [63:0] counter
    );
        spi_write(
            spi_item::REG_COUNTER_HI,
            counter[63:32]
        );
        spi_write(
            spi_item::REG_COUNTER_LO,
            counter[31:0]
        );
    endtask

    //Feature
    virtual task configure_aes(
        aes_mode_e   mode,
        bit          decrypt,
        int unsigned num_blocks,
        bit [127:0]  key,
        bit [127:0]  iv = '0,
        bit [63:0]   counter = '0
    );
        if (num_blocks < 1 || num_blocks > 256)
            `uvm_fatal("AES_CFG", "Invalid number of blocks")

        configure_key(key);
        configure_iv(iv);
        configure_counter(counter);
        spi_write(
            spi_item::REG_NUM_BLOCKS,
            num_blocks
        );

        spi_write(
            spi_item::REG_AES_CONTROL,
            {27'b0, mode, decrypt, 1'b0}
        );
    endtask


    // PLL CONTROL
    //Feature   
    virtual task enable_pll();
        // PLL enabled, divide by 8, USER ownership
        spi_write(
            spi_item::REG_SYSTEM_CONTROL,
            32'h0000000E
        );
    endtask

    //Feature
    virtual task wait_pll_locked();
        logic [31:0] status;
        repeat (MAX_PLL_POLLS) begin
            spi_read(
                spi_item::REG_SYSTEM_STATUS,
                status
            );
            if (status[0] === 1'b1) begin
                #12ns;
                `uvm_info("AES_PLL", "PLL locked", UVM_LOW)
                return;
            end
        end
        `uvm_fatal("AES_PLL", "Timeout waiting for PLL lock")
    endtask

    //Feature
    virtual task disable_pll();
        logic [31:0] status;
        spi_write(
            spi_item::REG_SYSTEM_CONTROL,
            32'h00000000
        );
        spi_read(
            spi_item::REG_SYSTEM_STATUS,
            status
        );
        if (status[0] !== 1'b0)
            `uvm_fatal("AES_PLL", "PLL still locked")
    endtask

    // MEMORY OWNERSHIP
    //Feature
    virtual task transfer_memory_to_aes();
        logic [31:0] status;
        spi_write(
            spi_item::REG_SYSTEM_CONTROL,
            32'h0000000F
        );
        spi_read(
            spi_item::REG_SYSTEM_CONTROL,
            status
        );

        if (status[3:0] !== 4'hF)
            `uvm_fatal("AES_MEM", "AES ownership mismatch")
    endtask

    //Feature
    virtual task transfer_memory_to_user();
        logic [31:0] status;
        spi_write(
            spi_item::REG_SYSTEM_CONTROL,
            32'h0000000E
        );
        spi_read(
            spi_item::REG_SYSTEM_CONTROL,
            status
        );
        if (status[3:0] !== 4'hE)
            `uvm_fatal("AES_MEM", "USER ownership mismatch")
    endtask

    // AES EXECUTION
    //Feature
    virtual task start_aes(
        aes_mode_e mode,
        bit decrypt = 1'b0
    );
        spi_write(
            spi_item::REG_AES_CONTROL,
            {27'b0, mode, decrypt, 1'b1}
        );
    endtask

    // tUVM_TIMOUT + FORKJOIN_ANY (TIME + REQ) - DISABLE_FORK SQUENCE TASK_LEVEL_TIMOUT
    // virtual task wait_aes_done(
    //     int unsigned expected_blocks
    // );
    //     logic [31:0] status;
    //     repeat (MAX_AES_POLLS) begin
    //         spi_read(
    //             spi_item::REG_AES_STATUS,
    //             status
    //         );
    //         if (status[2] !== 1'b0)
    //             `uvm_fatal("AES_STATUS",
    //                 $sformatf("AES error: %08h", status))

    //         if (status[1] === 1'b1) begin

    //             if (status[11:3] !== expected_blocks[8:0])
    //                 `uvm_fatal("AES_STATUS",
    //                     $sformatf(
    //                         "Expected blocks=%0d, completed=%0d",
    //                         expected_blocks,
    //                         status[11:3]
    //                     ))
    //             `uvm_info("AES_STATUS",
    //                 "AES operation completed", UVM_LOW)
    //             return;
    //         end
    //     end
    //     `uvm_fatal("AES_STATUS", "Timeout waiting for AES DONE")
    // endtask
    
    virtual task wait_aes_done(
        int unsigned expected_blocks
    );
        logic [31:0] status;

        fork
            begin
                fork
                    // Wait for AES completion
                    begin
                        forever begin
                            spi_read(spi_item::REG_AES_STATUS,status);

                            if (status[2] !== 1'b0)
                                `uvm_fatal("AES_STATUS", $sformatf("AES error: %08h",status ))

                            if (status[1] === 1'b1) begin

                                if (status[11:3] !== expected_blocks[8:0])
                                    `uvm_fatal("AES_STATUS", $sformatf("Expected blocks=%0d, completed=%0d", expected_blocks, status[11:3] ))

                                `uvm_info("AES_STATUS", "AES operation completed", UVM_LOW)

                                break;
                            end
                        end
                    end
                    // Task level timeout
                    begin
                        #(aes_done_timeout);
                        `uvm_fatal("AES_TIMEOUT",
                            $sformatf( "Timeout waiting for AES DONE: expected_blocks=%0d, status=%08h, timeout=%0t", expected_blocks, status, aes_done_timeout))
                    end

                join_any
                disable fork;
            end
        join
    endtask

    //Wait until BUSY is asserted before injecting the reset.
    virtual task wait_aes_busy();
        logic [31:0] status;
        repeat (MAX_AES_POLLS) begin
            spi_read(
                spi_item::REG_AES_STATUS,
                status
            );
            if (status[0] === 1'b1) begin
                `uvm_info("AES_STATUS", "AES busy", UVM_LOW)
                return;
            end
        end
        `uvm_fatal("AES_STATUS", "Timeout waiting for AES BUSY")
    endtask

    // RESULT CHECKING
    virtual task check_block(
        int unsigned block_index,
        bit [127:0] expected
    );
        logic [127:0] actual;
        read_block(block_index, actual);
        if (actual !== expected)

            `uvm_error("AES_CHECK",
                $sformatf(
                    "Block %0d FAIL: expected=%032h actual=%032h",
                    block_index, expected, actual
                ))

        else
            `uvm_info("AES_CHECK",
                $sformatf(
                    "Block %0d PASS: data=%032h",
                    block_index, actual
                ), UVM_LOW)
    endtask

    virtual task run_two_block_known_vector(
        string test_name,
        aes_mode_e mode,
        bit [127:0] key,
        bit [127:0] iv,
        bit [63:0] counter,
        bit [127:0] plaintext0,
        bit [127:0] plaintext1,
        bit [127:0] ciphertext0,
        bit [127:0] ciphertext1
    );
        `uvm_info("AES_SIMPLE", $sformatf("Starting %s", test_name), UVM_LOW)

        init_clock();
        apply_reset();

        write_block(0, plaintext0);
        write_block(1, plaintext1);
        check_block(0, plaintext0);
        check_block(1, plaintext1);

        configure_aes(
            .mode(mode),
            .decrypt(1'b0),
            .num_blocks(2),
            .key(key),
            .iv(iv),
            .counter(counter)
        );

        enable_pll();
        wait_pll_locked();
        transfer_memory_to_aes();
        start_aes(mode, 1'b0);
        wait_aes_done(2);
        transfer_memory_to_user();

        check_block(0, ciphertext0);
        check_block(1, ciphertext1);
        disable_pll();

        `uvm_info("AES_SIMPLE", $sformatf("Completed %s", test_name), UVM_LOW)
    endtask

    virtual task run_repeating_ecb_known_vector(
        int unsigned num_blocks,
        bit [127:0] key,
        bit [127:0] plaintext0,
        bit [127:0] plaintext1,
        bit [127:0] ciphertext0,
        bit [127:0] ciphertext1
    );
        if (num_blocks < 2 || num_blocks > 256)
            `uvm_fatal("AES_ECB", "num_blocks must be between 2 and 256")

        `uvm_info("AES_ECB", $sformatf("Running %0d ECB blocks", num_blocks), UVM_LOW)

        init_clock();
        apply_reset();

        for (int unsigned block_index = 0; block_index < num_blocks; block_index++) begin
            if ((block_index % 2) == 0) begin
                write_block(block_index, plaintext0);
                check_block(block_index, plaintext0);
            end else begin
                write_block(block_index, plaintext1);
                check_block(block_index, plaintext1);
            end
        end

        configure_aes(
            .mode(AES_ECB),
            .decrypt(1'b0),
            .num_blocks(num_blocks),
            .key(key)
        );

        enable_pll();
        wait_pll_locked();
        transfer_memory_to_aes();
        start_aes(AES_ECB, 1'b0);
        wait_aes_done(num_blocks);
        transfer_memory_to_user();

        for (int unsigned block_index = 0; block_index < num_blocks; block_index++) begin
            if ((block_index % 2) == 0)
                check_block(block_index, ciphertext0);
            else
                check_block(block_index, ciphertext1);
        end

        disable_pll();
    endtask

endclass