`uvm_analysis_imp_decl(_cov_spi)
`uvm_analysis_imp_decl(_cov_mem)
`uvm_analysis_imp_decl(_cov_rst)

class minisoc_cov extends uvm_component;
    `uvm_component_utils(minisoc_cov)

    bit [127:0] key;
    bit [127:0] iv;
    bit [63:0] counter;
    bit [2:0] mode;
    bit mode_valid;
    bit decrypt;
    bit [8:0] num_blocks;
    bit [3:0] key_words_valid;
    bit [3:0] iv_words_valid;
    bit [1:0] counter_words_valid;
    bit num_blocks_valid;

    // TLM analysis implementations
    uvm_analysis_imp_cov_spi #(spi_item, minisoc_cov) spi_imp;
    uvm_analysis_imp_cov_mem #(mem_item, minisoc_cov) mem_imp;
    uvm_analysis_imp_cov_rst #(rst_item, minisoc_cov) rst_imp;
    //////////////////////////////////////  Bottom-UP
    // RST
    covergroup cov_rst_cg with function sample(bit rst_n);
        option.per_instance = 1;
        cov_rst_assert_deassert_cp: coverpoint rst_n {
            bins asserted = {0};
            bins released = {1};
            bins assert_edge = (1=>0);
            bins deassert_edge = (0=>1);
        }
    endgroup
    // MEM
    covergroup cov_mem_cg with function sample(bit wr_en);
        option.per_instance = 1;
        cov_mem_rw_cp: coverpoint wr_en {
            bins read = {0};
            bins write = {1};
        }
    endgroup
    // SPI
    covergroup cov_spi_cg with function sample(bit rd, bit [5:0] addr);
        option.per_instance = 1;
        cov_spi_rw_cp: coverpoint rd {
            bins write = {0};
            bins read = {1};
        }
    endgroup

    covergroup cov_spi_fields_cg with function sample(bit [5:0] addr, bit [31:0] data);
        option.per_instance = 1;
        blocks: coverpoint data[8:0] iff (addr == 10) {
            bins invalid_count = {0};
            bins valid[] = {[1:256]};
        }
        mode: coverpoint data[4:2] iff (addr == 11) {
            bins valid[] = {[0:5]};
            bins reserved[] = {6,7};
        }
        decrypt: coverpoint data[1] iff (addr == 11);
        start: coverpoint data[0] iff (addr == 11);
        owner: coverpoint data[0] iff (addr == 14);
        pll_enable: coverpoint data[1] iff (addr == 14);
        divider: coverpoint data[3:2] iff (addr == 14);
    endgroup

    covergroup cov_spi_status_cg with function sample(bit [5:0] addr, bit [31:0] data);
        option.per_instance = 1;
        busy: coverpoint data[0] iff (addr == 12);
        done: coverpoint data[1] iff (addr == 12);
        error: coverpoint data[2] iff (addr == 12);
        blocks_done: coverpoint data[11:3] iff (addr == 12) {
            bins minimum = {0};
            bins lower   = {[1:127]};
            bins upper   = {[128:255]};
            bins maximum = {256};
        }
        locked: coverpoint data[0] iff (addr == 15);
    endgroup

    covergroup cov_spi_mode_status_cg with function sample(
        bit [2:0] mode, bit [2:0] status
    );
        option.per_instance = 1;

        aes_mode: coverpoint mode {
            bins ECB = {0};
            bins CBC = {1};
            bins PCBC = {2};
            bins CFB = {3};
            bins OFB = {4};
            bins CTR = {5};
            bins reserved = {6, 7};
        }

        aes_status: coverpoint status {
            bins idle            = {3'b000};
            bins busy            = {3'b001};
            bins done            = {3'b010};
            bins error           = {3'b100};
            bins busy_done       = {3'b011};
            bins busy_error      = {3'b101};
            bins done_error      = {3'b110};
            bins busy_done_error = {3'b111};
        }
        mode_status_cross: cross aes_mode, aes_status;
    endgroup

    // AES: configuration reconstructed from SPI requests, not confirmed
    covergroup cov_aes_cg with function sample(
        bit [2:0] mode, bit decrypt,
        bit [8:0] num_blocks, bit num_valid,
        bit [127:0] key, bit key_valid,
        bit [127:0] iv, bit iv_valid,
        bit [63:0] counter, bit counter_valid
    );
        option.per_instance = 1;
        cov_aes_mode_cp: coverpoint mode {
            bins ECB = {0};
            bins CBC = {1};
            bins PCBC = {2};
            bins CFB = {3};
            bins OFB = {4};
            bins CTR = {5};
        }
        cov_aes_is_encrypt_cp: coverpoint !decrypt {
            bins encrypt = {1};
            bins decrypt = {0};
        }
        cov_aes_num_blocks_cp: coverpoint num_blocks iff (num_valid) {
            bins count[] = {[1:256]};
        }

        cov_aes_blocks_cross_cp: coverpoint num_blocks iff (num_valid) {
            bins single_block    = {1};
            bins multiple_blocks = {[2:255]};
            bins maximum_blocks  = {256};
        }

        cov_aes_mode_blocks_cross: cross cov_aes_mode_cp, cov_aes_blocks_cross_cp;

        cov_aes_key_cp: coverpoint key iff (key_valid) {
            bins minimum = {0};
            bins lower   = {[1 : 128'h7FFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF]};
            bins upper   = {[128'h8000_0000_0000_0000_0000_0000_0000_0000 :
                             128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFE]};
            bins maximum = {128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF};
        }

        cov_aes_iv_cp: coverpoint iv iff (iv_valid && (mode inside {[1:5]})) {
            bins minimum = {0};
            bins lower   = {[1 : 128'h7FFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF]};
            bins upper   = {[128'h8000_0000_0000_0000_0000_0000_0000_0000 :
                             128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFE]};
            bins maximum = {128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF};
        }

        cov_aes_counter_cp: coverpoint counter iff (counter_valid && mode == 5) {
            bins minimum = {0};
            bins lower   = {[1 : 64'h7FFF_FFFF_FFFF_FFFF]};
            bins upper   = {[64'h8000_0000_0000_0000 : 64'hFFFF_FFFF_FFFF_FFFE]};
            bins maximum = {64'hFFFF_FFFF_FFFF_FFFF};
        }
    endgroup

    // Constructor
    function new(string name = "minisoc_cov", uvm_component parent = null);
        super.new(name, parent);
        rst_imp = new("rst_imp", this);
        mem_imp = new("mem_imp", this);
        spi_imp = new("spi_imp", this);

        cov_mem_cg = new();
        cov_spi_cg = new();
        cov_spi_fields_cg = new();
        cov_spi_status_cg = new();
        cov_spi_mode_status_cg = new();
        cov_rst_cg = new();
        cov_aes_cg = new();
    endfunction

    virtual function void write_cov_spi(spi_item item);
        bit [31:0] data;

        if (item == null)
            return;
        cov_spi_cg.sample(item.is_read, item.addr);

        if (item.is_read == spi_item::SPI_READ) begin
            data = item.read_data;
            cov_spi_status_cg.sample(item.addr, data);
            if (item.addr == spi_item::REG_AES_STATUS && mode_valid)
                cov_spi_mode_status_cg.sample(mode, data[2:0]);
            return;
        end

        data = item.write_data;
        cov_spi_fields_cg.sample(item.addr, data);

        case (item.addr)
            spi_item::REG_KEY0: begin
                key[127:96] = data;
                key_words_valid[0] = 1'b1;
            end
            spi_item::REG_KEY1: begin
                key[95:64] = data;
                key_words_valid[1] = 1'b1;
            end
            spi_item::REG_KEY2: begin
                key[63:32] = data;
                key_words_valid[2] = 1'b1;
            end
            spi_item::REG_KEY3: begin
                key[31:0] = data;
                key_words_valid[3] = 1'b1;
            end
            spi_item::REG_IV0: begin
                iv[127:96] = data;
                iv_words_valid[0] = 1'b1;
            end
            spi_item::REG_IV1: begin
                iv[95:64] = data;
                iv_words_valid[1] = 1'b1;
            end
            spi_item::REG_IV2: begin
                iv[63:32] = data;
                iv_words_valid[2] = 1'b1;
            end
            spi_item::REG_IV3: begin
                iv[31:0] = data;
                iv_words_valid[3] = 1'b1;
            end
            spi_item::REG_COUNTER_HI: begin
                counter[63:32] = data;
                counter_words_valid[1] = 1'b1;
            end
            spi_item::REG_COUNTER_LO: begin
                counter[31:0] = data;
                counter_words_valid[0] = 1'b1;
            end
            spi_item::REG_NUM_BLOCKS: begin
                num_blocks = data[8:0];
                num_blocks_valid = (data inside {[1:256]});
            end
            spi_item::REG_AES_CONTROL: begin
                mode = data[4:2];
                mode_valid = 1'b1;
                decrypt = data[1];
                if (data[0]) begin
                    cov_aes_cg.sample(
                        mode,
                        decrypt,
                        num_blocks,
                        num_blocks_valid,
                        key,
                        (&key_words_valid),
                        iv,
                        (&iv_words_valid),
                        counter,
                        (&counter_words_valid)
                    );
                end
            end
            default: begin
            end
        endcase
    endfunction

    virtual function void write_cov_mem(mem_item item);
        if (item == null)
            return;
        cov_mem_cg.sample(item.wr_en);
    endfunction

    virtual function void write_cov_rst(rst_item item);
        if (item == null)
            return;
        cov_rst_cg.sample(item.is_high);

        if (!item.is_high) begin
            mode_valid = 1'b0;
            key_words_valid = '0;
            iv_words_valid = '0;
            counter_words_valid = '0;
            num_blocks_valid = 1'b0;
        end
    endfunction
endclass

// `uvm_analysis_imp_decl(_cov_spi)
// `uvm_analysis_imp_decl(_cov_mem)
// `uvm_analysis_imp_decl(_cov_rst)

// class minisoc_cov extends uvm_component;
//     `uvm_component_utils(minisoc_cov)

//     bit [127:0] key;
//     bit [127:0] iv;
//     bit [63:0] counter;
//     bit [2:0] mode;
//     bit mode_valid;
//     bit decrypt;
//     bit [8:0] num_blocks;
//     bit [3:0] key_words_valid;
//     bit [3:0] iv_words_valid;
//     bit [1:0] counter_words_valid;
//     bit num_blocks_valid;

//     // TLM analysis implementations
//     uvm_analysis_imp_cov_spi #(spi_item, minisoc_cov) spi_imp;
//     uvm_analysis_imp_cov_mem #(mem_item, minisoc_cov) mem_imp;
//     uvm_analysis_imp_cov_rst #(rst_item, minisoc_cov) rst_imp;

//     function automatic int unsigned data_class(
//         input bit [127:0] value,
//         input int unsigned width
//     );
//         bit all_zero;
//         bit all_ones;
//         bit alternating;
//         all_zero = 1'b1;
//         all_ones = 1'b1;
//         alternating = 1'b1;

//         if (width == 0 || width > 128)
//             return 3;

//         for (int i = 0; i < width; i++) begin
//             all_zero &= ~value[i];
//             all_ones &= value[i];
//             if (i > 0)
//                 alternating &= value[i] != value[i-1];
//         end

//         if (all_zero)
//             return 0;
//         if (all_ones)
//             return 1;
//         if (alternating)
//             return 2;
//         return 3;
//     endfunction

//     // Covergroups
//     ////////////////////// Bottom --Up //////////////////////////////////
//     // Rst
//     covergroup cov_rst_cg with function sample(bit rst_n);
//         option.per_instance = 1;
//         cov_rst_assert_deassert_cp: coverpoint rst_n {
//             bins asserted = {0}; 
//             bins released = {1};
//             bins assert_edge = (1=>0); 
//             bins deassert_edge = (0=>1);
//         }
//     endgroup
//     // Mem
//     covergroup cov_mem_cg with function sample(bit wr_en);
//         option.per_instance = 1;
//         cov_mem_rw_cp: coverpoint wr_en {
//             bins read = {0};
//             bins write = {1};
//         }
//     endgroup
//     // Spi
//     covergroup cov_spi_cg with function sample(bit rd, bit [5:0] addr);
//         option.per_instance = 1;
//         cov_spi_rw_cp: coverpoint rd { 
//             bins write = {0};
//             bins read = {1}; 
//             }
//     endgroup

//     covergroup cov_spi_fields_cg with function sample(bit [5:0] addr, bit [31:0] data);
//         option.per_instance = 1;
//         blocks: coverpoint data[8:0] iff (addr == 10) {
//             bins zero = {0};
//             bins valid[] = {[1:256]}; //Se o valor for entre 1 e 256, é válido. Se for 0, não é válido. Se for maior que 256, é inválido.
//         }
//         mode: coverpoint data[4:2] iff (addr == 11) {
//             bins valid[] = {[0:5]};
//             bins reserved[] = {6,7};
//         }
//         decrypt: coverpoint data[1] iff (addr == 11); // Quando adress [aes-ctrl] é 11, 1 = decrypt, 0 = encrypt
//         start: coverpoint data[0] iff (addr == 11);
//         owner: coverpoint data[0] iff (addr == 14);
//         pll_enable: coverpoint data[1] iff (addr == 14);
//         divider: coverpoint data[3:2] iff (addr == 14);
//     endgroup

//     covergroup cov_spi_status_cg with function sample(bit [5:0] addr, bit [31:0] data);
//         option.per_instance = 1;
//         busy: coverpoint data[0] iff (addr == 12);
//         done: coverpoint data[1] iff (addr == 12);
//         error: coverpoint data[2] iff (addr == 12);
//         blocks_done: coverpoint data[11:3] iff (addr == 12) {
//         bins zero = {0};
//         bins intermediate = {[1:255]};
//         bins max = {256};
//         }
//         locked: coverpoint data[0] iff (addr == 15);
//     endgroup

//     covergroup cov_spi_mode_status_cg with function sample(
//         bit [2:0] mode, bit [2:0] status
//     );
//         option.per_instance = 1;
//         aes_mode: coverpoint mode {
//             bins ECB = {0};
//             bins CBC = {1};
//             bins PCBC = {2};
//             bins CFB = {3};
//             bins OFB = {4};
//             bins CTR = {5};
//             bins reserved = {6, 7};
//         }
//         aes_status: coverpoint status {
//             bins idle = {3'b000};
//             bins busy = {3'b001};
//             bins done = {3'b010};
//             bins error = {3'b100};
//             bins busy_done = {3'b011};
//             bins busy_error = {3'b101};
//             bins done_error = {3'b110};
//             bins busy_done_error = {3'b111};
//         }
//         mode_status_cross: cross aes_mode, aes_status;
//     endgroup

//     // AES: configuration reconstructed from SPI requests, not confirmed
//     covergroup cov_aes_cg with function sample(
//         bit [2:0] mode, bit decrypt,
//         bit [8:0] num_blocks, bit num_valid,
//         bit [127:0] key, bit key_valid,
//         bit [127:0] iv, bit iv_valid,
//         bit [63:0] counter, bit counter_valid
//     );
//         option.per_instance = 1;
//         cov_aes_mode_cp: coverpoint mode {
//             bins ECB = {0};
//             bins CBC = {1};
//             bins PCBC = {2};
//             bins CFB = {3};
//             bins OFB = {4};
//             bins CTR = {5};
//         }
//         cov_aes_is_encrypt_cp: coverpoint !decrypt {
//             bins encrypt = {1};
//             bins decrypt = {0};
//         }
//         cov_aes_num_blocks_cp: coverpoint num_blocks iff (num_valid) {
//             bins count[] = {[1:256]};
//         }
//         cov_aes_blocks_cross_cp: coverpoint num_blocks iff (num_valid) {
//             bins single_block = {1};
//             bins multiple_blocks = {[2:255]};
//             bins maximum_blocks = {256};
//         }
//         cov_aes_mode_blocks_cross: cross
//             cov_aes_mode_cp, cov_aes_blocks_cross_cp;
//         cov_aes_key_cp: coverpoint data_class(key,128) iff (key_valid) {
//             bins zero={0};
//             bins ones={1}; 
//             bins alternating={2}; 
//             bins other={3};
//         }
//         cov_aes_iv_cp: coverpoint data_class(iv,128)
//             iff (iv_valid && (mode inside {[1:5]})) {
//             bins zero={0};
//             bins ones={1};
//             bins alternating={2};
//             bins other={3};
//         }
//         cov_aes_counter_cp: coverpoint data_class({64'b0,counter},64)
//             iff (counter_valid && mode == 5) {
//             bins zero={0};
//             bins ones={1};
//             bins alternating={2};
//             bins other={3};
//         }
//     endgroup

//     ////////////////////// Top--Down //////////////////////////////////
    
//     // Constructor
//     function new(string name = "minisoc_cov", uvm_component parent = null);
//         super.new(name, parent);
//         rst_imp = new("rst_imp", this);
//         mem_imp = new("mem_imp", this);
//         spi_imp = new("spi_imp", this);
//         cov_mem_cg = new();
//         cov_spi_cg = new();
//         cov_spi_fields_cg = new();
//         cov_spi_status_cg = new();
//         cov_spi_mode_status_cg = new();
//         cov_rst_cg = new();
//         cov_aes_cg = new();
//     endfunction

//     // Writes
//     virtual function void write_cov_spi(spi_item item);
//         bit [31:0] data;

//         if (item == null)
//             return;
//         cov_spi_cg.sample(item.is_read, item.addr);

//         if (item.is_read == spi_item::SPI_READ) begin
//             data = item.read_data;
//             cov_spi_status_cg.sample(item.addr, data);
//             if (item.addr == spi_item::REG_AES_STATUS && mode_valid)
//                 cov_spi_mode_status_cg.sample(mode, {data[2], data[1], data[0]} );
//             return;
//         end

//         data = item.write_data;
//         cov_spi_fields_cg.sample(item.addr, data);

//         case (item.addr)
//             spi_item::REG_KEY0: begin
//                 key[127:96] = data;
//                 key_words_valid[0] = 1'b1;
//             end
//             spi_item::REG_KEY1: begin
//                 key[95:64] = data;
//                 key_words_valid[1] = 1'b1;
//             end
//             spi_item::REG_KEY2: begin
//                 key[63:32] = data;
//                 key_words_valid[2] = 1'b1;
//             end
//             spi_item::REG_KEY3: begin
//                 key[31:0] = data;
//                 key_words_valid[3] = 1'b1;
//             end
//             spi_item::REG_IV0: begin
//                 iv[127:96] = data;
//                 iv_words_valid[0] = 1'b1;
//             end
//             spi_item::REG_IV1: begin
//                 iv[95:64] = data;
//                 iv_words_valid[1] = 1'b1;
//             end
//             spi_item::REG_IV2: begin
//                 iv[63:32] = data;
//                 iv_words_valid[2] = 1'b1;
//             end
//             spi_item::REG_IV3: begin
//                 iv[31:0] = data;
//                 iv_words_valid[3] = 1'b1;
//             end
//             spi_item::REG_COUNTER_HI: begin
//                 counter[63:32] = data;
//                 counter_words_valid[1] = 1'b1;
//             end
//             spi_item::REG_COUNTER_LO: begin
//                 counter[31:0] = data;
//                 counter_words_valid[0] = 1'b1;
//             end
//             spi_item::REG_NUM_BLOCKS: begin
//                 num_blocks = data[8:0];
//                 num_blocks_valid = (data inside {[1:256]});
//             end
//             spi_item::REG_AES_CONTROL: begin
//                 mode = data[4:2];
//                 mode_valid = 1'b1;
//                 decrypt = data[1];
//                 if (data[0]) begin
//                     cov_aes_cg.sample(
//                         mode,
//                         decrypt,
//                         num_blocks,
//                         num_blocks_valid,
//                         key,
//                         (&key_words_valid),
//                         iv,
//                         (&iv_words_valid),
//                         counter,
//                         (&counter_words_valid)
//                     );
//                 end
//             end
//             default: begin
//             end
//         endcase
//     endfunction

//     virtual function void write_cov_mem(mem_item item);
//         if (item == null)
//             return;
//         cov_mem_cg.sample(item.wr_en);
//     endfunction

//     virtual function void write_cov_rst(rst_item item);
//         if (item == null)
//             return;
//         cov_rst_cg.sample(item.is_high);

//         if (!item.is_high) begin
//             mode_valid = 1'b0;
//             key_words_valid = '0;
//             iv_words_valid = '0;
//             counter_words_valid = '0;
//             num_blocks_valid = 1'b0;
//         end
//     endfunction
// endclass