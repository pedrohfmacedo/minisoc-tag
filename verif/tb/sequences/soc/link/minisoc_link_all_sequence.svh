class minisoc_link_all_sequence extends minisoc_virtual_base_sequence;
    `uvm_object_utils(minisoc_link_all_sequence)

    function new(string name = "minisoc_link_all_sequence");
        super.new(name);
    endfunction

    virtual task body();
        minisoc_link_ecb_sequence  ecb_seq;
        minisoc_link_cbc_sequence  cbc_seq;
        minisoc_link_pcbc_sequence pcbc_seq;
        minisoc_link_cfb_sequence  cfb_seq;
        minisoc_link_ofb_sequence  ofb_seq;
        minisoc_link_ctr_sequence  ctr_seq;

        `uvm_info("LINK_ALL_SEQ",
            "Starting all linked AES sequences",
            UVM_LOW)

        if (p_sequencer == null)
            `uvm_fatal("LINK_ALL_SEQ", "Virtual Sequencer is null")

        ecb_seq  = minisoc_link_ecb_sequence::type_id::create("ecb_seq");
        cbc_seq  = minisoc_link_cbc_sequence::type_id::create("cbc_seq");
        pcbc_seq = minisoc_link_pcbc_sequence::type_id::create("pcbc_seq");
        cfb_seq  = minisoc_link_cfb_sequence::type_id::create("cfb_seq");
        ofb_seq  = minisoc_link_ofb_sequence::type_id::create("ofb_seq");
        ctr_seq  = minisoc_link_ctr_sequence::type_id::create("ctr_seq");

        ecb_seq.start(p_sequencer, this);
        cbc_seq.start(p_sequencer, this);
        pcbc_seq.start(p_sequencer, this);
        cfb_seq.start(p_sequencer, this);
        ofb_seq.start(p_sequencer, this);
        ctr_seq.start(p_sequencer, this);

        `uvm_info("LINK_ALL_SEQ",
            "All linked AES sequences completed",
            UVM_LOW)
    endtask
endclass
