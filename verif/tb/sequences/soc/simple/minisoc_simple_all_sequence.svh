class minisoc_simple_all_sequence extends minisoc_virtual_base_sequence;
    `uvm_object_utils(minisoc_simple_all_sequence)

    minisoc_ecb_sequence  ecb_seq;
    minisoc_cbc_sequence  cbc_seq;
    minisoc_pcbc_sequence pcbc_seq;
    minisoc_cfb_sequence  cfb_seq;
    minisoc_ofb_sequence  ofb_seq;
    minisoc_ctr_sequence  ctr_seq;

    function new(string name = "minisoc_simple_all_sequence");
        super.new(name);
    endfunction

    virtual task body();
        `uvm_info("SIMPLE_ALL",
            "Starting all simple AES sequences",
            UVM_LOW)

        if (p_sequencer == null)
            `uvm_fatal("SIMPLE_ALL", "Virtual Sequencer is null")

        ecb_seq = minisoc_ecb_sequence::type_id::create("ecb_seq");
        ecb_seq.start(p_sequencer, this);

        cbc_seq = minisoc_cbc_sequence::type_id::create("cbc_seq");
        cbc_seq.start(p_sequencer, this);

        pcbc_seq = minisoc_pcbc_sequence::type_id::create("pcbc_seq");
        pcbc_seq.start(p_sequencer, this);

        cfb_seq = minisoc_cfb_sequence::type_id::create("cfb_seq");
        cfb_seq.start(p_sequencer, this);

        ofb_seq = minisoc_ofb_sequence::type_id::create("ofb_seq");
        ofb_seq.start(p_sequencer, this);

        ctr_seq = minisoc_ctr_sequence::type_id::create("ctr_seq");
        ctr_seq.start(p_sequencer, this);

        `uvm_info("SIMPLE_ALL",
            "All simple AES sequences completed",
            UVM_LOW)
    endtask
endclass
