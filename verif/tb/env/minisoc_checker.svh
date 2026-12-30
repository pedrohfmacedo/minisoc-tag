// Checkers aplicado apenas para verificar o protocolo de leitura e escrita do spi
`uvm_analysis_imp_decl(_check_spi)

class minisoc_check extends uvm_component;
    `uvm_component_utils(minisoc_check)

    uvm_analysis_imp_check_spi #(spi_item, minisoc_check) spi_imp; //has-a

    function new(string name, uvm_component parent); // constructor
        super.new(name, parent);
        spi_imp = new("spi_imp", this);
    endfunction

    // Receive SPI transactions
    virtual function void write_check_spi(spi_item tr);
        if (tr.is_read == spi_item::SPI_READ)
            check_spi_read(tr);
        else
            check_spi_write(tr);
    endfunction

    // SPI WRITE CHECKER
    virtual function void check_spi_write(spi_item tr);

        case (tr.addr)
            // Read-only registers
            spi_item::REG_AES_STATUS,
            spi_item::REG_SYSTEM_STATUS,
            spi_item::REG_VERSION: begin
                `uvm_warning("CHECK",$sformatf(
                        "Write attempt to read-only register: %s", tr.addr.name()
                    ))
            end

            // NUM_BLOCKS: bits [8:0]
            spi_item::REG_NUM_BLOCKS:check_write_mask(tr, 32'h000001FF);
            // AES_CONTROL: bits [4:0]
            spi_item::REG_AES_CONTROL:check_write_mask(tr, 32'h0000001F);
            // SYSTEM_CONTROL: bits [3:0]
            spi_item::REG_SYSTEM_CONTROL: check_write_mask(tr, 32'h0000000F);

            // Full 32-bit registers
            spi_item::REG_KEY0,
            spi_item::REG_KEY1,
            spi_item::REG_KEY2,
            spi_item::REG_KEY3,
            spi_item::REG_IV0,
            spi_item::REG_IV1,
            spi_item::REG_IV2,
            spi_item::REG_IV3,
            spi_item::REG_COUNTER_HI,
            spi_item::REG_COUNTER_LO: ;

            // NOP command
            spi_item::REG_NOP: ;

            // Unmapped register
            default:
                `uvm_warning("CHECK", $sformatf( "Write to unmapped address: %02h", tr.addr))
        endcase
    endfunction

    // SPI READ CHECKER
    virtual function void check_spi_read(spi_item tr);
        case (tr.addr)
            spi_item::REG_AES_STATUS:check_aes_status(tr);
            spi_item::REG_VERSION:check_version(tr);
            spi_item::REG_AES_CONTROL: begin
                check_read_mask(tr, 32'h0000001F);
                // START must read as zero
                if (tr.read_data[0] != 1'b0)
                    `uvm_error("CHECK", "START bit must read as zero")
            end

            spi_item::REG_SYSTEM_STATUS: check_read_mask(tr, 32'h00000001);
            spi_item::REG_SYSTEM_CONTROL: check_read_mask(tr, 32'h0000000F);
            spi_item::REG_NUM_BLOCKS: check_read_mask(tr, 32'h000001FF);

            // Full 32-bit registers
            spi_item::REG_KEY0,
            spi_item::REG_KEY1,
            spi_item::REG_KEY2,
            spi_item::REG_KEY3,
            spi_item::REG_IV0,
            spi_item::REG_IV1,
            spi_item::REG_IV2,
            spi_item::REG_IV3,
            spi_item::REG_COUNTER_HI,
            spi_item::REG_COUNTER_LO: ;
            spi_item::REG_NOP: ;
            // Unmapped address must return zero
            default: begin
                if (tr.read_data != 32'h00000000)
                    `uvm_error("CHECK", $sformatf( "Invalid readback from address %02h", tr.addr))
            end
        endcase
    endfunction

    // WRITE MASK CHECKER
    function void check_write_mask( spi_item tr,bit [31:0] mask);
        if ((tr.write_data & ~mask) != '0)
            `uvm_warning("CHECK",
                $sformatf( "Writing reserved bits: addr=%02h data=%08h", tr.addr, tr.write_data))
    endfunction

    // READ MASK CHECKER
    function void check_read_mask( spi_item tr,bit [31:0] mask);
        if ((tr.read_data & ~mask) != '0)
            `uvm_error("CHECK",
                $sformatf( "Reserved bits are not zero: addr=%02h data=%08h", tr.addr, tr.read_data))
    endfunction

    // AES STATUS CHECKER
    function void check_aes_status(spi_item tr);
        check_read_mask(tr, 32'h00000FFF);
        if (tr.read_data[11:3] > 256)
            `uvm_error("CHECK","Invalid BLOCKS_DONE value")
    endfunction

    // VERSION CHECKER
    function void check_version(spi_item tr);
        if (tr.read_data != 32'h00010100)
            `uvm_error("CHECK","Invalid VERSION register")
    endfunction
endclass