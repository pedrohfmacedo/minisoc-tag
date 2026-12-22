class minisoc_test_random_all extends minisoc_test_base;
    `uvm_component_utils(minisoc_test_random_all)

    function new(string name = "minisoc_test_random_all", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        minisoc_virtual_base_sequence::type_id::set_type_override(
            minisoc_random_all_sequence::get_type()
        );
        super.build_phase(phase);
    endfunction
endclass
