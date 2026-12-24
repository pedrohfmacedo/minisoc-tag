`uvm_analysis_imp_decl(_expected)
`uvm_analysis_imp_decl(_actual)

class minisoc_scb extends uvm_scoreboard;
    `uvm_component_utils(minisoc_scb)

    // TLM interfaces - has-a
    uvm_analysis_imp_expected #(mem_item, minisoc_scb) expected_imp;
    uvm_analysis_imp_actual   #(mem_item, minisoc_scb) actual_imp;

    // Transaction queues, essa fila indica o tamanho da variavel
    mem_item expected_queue[$]; // guarda os dados espereados pelo refmod
    mem_item actual_queue[$]; // Guarda os dados reais obsverdos na memória do DUT (via monitor)

    // Counters
    int unsigned match_count; // Pass
    int unsigned mismatch_count; // Fail

    // Component setup and phases
    function new(string name, uvm_component parent);
        super.new(name, parent);
        expected_imp = new("expected_imp", this);
        actual_imp   = new("actual_imp", this);
    endfunction 

    // Check pending transactions
    virtual function void check_phase(uvm_phase phase);
        super.check_phase(phase);

        if (expected_queue.size() != 0 || actual_queue.size() != 0)
            `uvm_error("SCB", "Unmatched transactions")

        if (match_count + mismatch_count == 0)
            `uvm_warning("SCB", "No comparisons performed")
    endfunction

    // Final report
    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("SCB", $sformatf( "\nSCOREBOARD SUMMARY\nMatches: %0d\nMismatches: %0d\nTotal: %0d",
                match_count, mismatch_count, match_count + mismatch_count), HIGH)
    endfunction

    // TLM callbacks
    // Receive expected transaction (Callback associado a imp | chega na port e encaminha para imp)
    virtual function void write_expected(mem_item item);
        mem_item tr;
        tr = mem_item::type_id::create("expected");
        tr.addr = item.addr;
        tr.data = item.data;
        expected_queue.push_back(tr);
        compare_transactions();
    endfunction 
 
    // Receive actual transaction (Callback associado a imp | chega na port e encaminha para imp)
    virtual function void write_actual(mem_item item);
        mem_item tr;
        // Ignore memory writes
        if (item.wr_en)
            return;
        tr = mem_item::type_id::create("actual");
        tr.addr = item.addr;
        tr.data = item.data;
        actual_queue.push_back(tr);
        compare_transactions();
    endfunction 

    // Compare expected and actual transactions
    virtual function void compare_transactions();
        mem_item exp;
        mem_item act;
        while (expected_queue.size() > 0 && actual_queue.size() > 0) begin
            exp = expected_queue.pop_front();
            act = actual_queue.pop_front();

            if (exp.addr !== act.addr || exp.data !== act.data || $isunknown(act.data)) begin
                mismatch_count++;
                `uvm_error("SCB", $sformatf( "FAIL: exp_addr=%0d act_addr=%0d expected=%08h actual=%08h",
                        exp.addr, act.addr, exp.data, act.data))
            end
            else begin
                match_count++;
                `uvm_info("SCB", $sformatf( "PASS: addr=%0d data=%08h", act.addr, act.data), UVM_HIGH)
            end
        end
    endfunction
endclass
