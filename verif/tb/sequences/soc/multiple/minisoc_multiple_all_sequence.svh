
class minisoc_multiple_all_sequence extends minisoc_virtual_base_sequence;
    `uvm_object_utils(minisoc_multiple_all_sequence)

    function new(string name = "minisoc_multiple_all_sequence");
        super.new(name);
    endfunction

    virtual task body();
        minisoc_multiple_ecb_sequence  ecb_seq;
        minisoc_multiple_cbc_sequence  cbc_seq;
        minisoc_multiple_pcbc_sequence pcbc_seq;
        minisoc_multiple_cfb_sequence  cfb_seq;
        minisoc_multiple_ofb_sequence  ofb_seq;
        minisoc_multiple_ctr_sequence  ctr_seq;

        `uvm_info("MULTIPLE_ALL_SEQ", "Starting all multiblock AES sequences", UVM_LOW)

        if (p_sequencer == null)
            `uvm_fatal("MULTIPLE_ALL_SEQ", "Virtual Sequencer is null")

        ecb_seq  = minisoc_multiple_ecb_sequence::type_id::create("ecb_seq");
        cbc_seq  = minisoc_multiple_cbc_sequence::type_id::create("cbc_seq");
        pcbc_seq = minisoc_multiple_pcbc_sequence::type_id::create("pcbc_seq");
        cfb_seq  = minisoc_multiple_cfb_sequence::type_id::create("cfb_seq");
        ofb_seq  = minisoc_multiple_ofb_sequence::type_id::create("ofb_seq");
        ctr_seq  = minisoc_multiple_ctr_sequence::type_id::create("ctr_seq");

        ecb_seq.start(p_sequencer, this);
        cbc_seq.start(p_sequencer, this);
        pcbc_seq.start(p_sequencer, this);
        cfb_seq.start(p_sequencer, this);
        ofb_seq.start(p_sequencer, this);
        ctr_seq.start(p_sequencer, this);

        `uvm_info("MULTIPLE_ALL_SEQ", "All multiblock AES sequences completed", UVM_LOW)

    endtask

endclass
