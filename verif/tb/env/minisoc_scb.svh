class minisoc_scb extends uvm_scoreboard;
    `uvm_component_utils(minisoc_scb)

    // Analysis FIFOs
    uvm_tlm_analysis_fifo #(mem_item) expected_fifo;
    uvm_tlm_analysis_fifo #(mem_item) actual_fifo;

    // Counters
    int unsigned match_count;
    int unsigned mismatches;

    // Constructor
    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    // Build phase
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        expected_fifo = new("expected_fifo", this);
        actual_fifo   = new("actual_fifo", this);

    endfunction

    // Compare transactions
    virtual task run_phase(uvm_phase phase);
        mem_item exp;
        mem_item act;

        forever begin
            actual_fifo.get(act);
            // Ignore memory writes
            if (act.wr_en)
                continue;
                
            expected_fifo.get(exp);
            if (exp.addr !== act.addr || exp.data !== act.data || $isunknown(act.data)) begin
                mismatches++;
                `uvm_error("SCB", $sformatf(
                        "FAIL: exp_addr=%0d act_addr=%0d exp=%08h act=%08h",
                        exp.addr, act.addr, exp.data, act.data))
            end
            else begin
                match_count++;
                `uvm_info("SCB", $sformatf( "PASS: addr=%0d data=%08h", act.addr, act.data), UVM_MEDIUM)
            end

        end
    endtask

    // Final report
    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("SCB", $sformatf( "Matches: %0d | Mismatches: %0d", match_count, mismatches), UVM_LOW)
    endfunction 

endclass 
// class minisoc_scb extends uvm_scoreboard;
//     `uvm_component_utils(minisoc_scb)

//     // TLM analysis FIFOs
//     uvm_tlm_analysis_fifo #(mem_item) expected_fifo;
//     uvm_tlm_analysis_fifo #(mem_item) actual_fifo;

//     // Transaction queues, essa fila indica o tamanho da variavel
//     mem_item expected_queue[$]; // guarda os dados espereados pelo refmod
//     mem_item actual_queue[$]; // Guarda os dados reais obsverdos na memória do DUT (via monitor)

//     // Counters
//     int unsigned match_count; // Pass
//     int unsigned mismatch_count; // Fail

//     // Component setup and phases
//     function new(string name, uvm_component parent);
//         super.new(name, parent);
//         expected_fifo = new("expected_fifo", this);
//         actual_fifo   = new("actual_fifo", this);
//     endfunction

//     // Receive FIFO transactions
//     virtual task receive_expected();
//         mem_item item;
//         mem_item tr;

//         forever begin
//             expected_fifo.get(item);
//             tr = mem_item::type_id::create("expected");
//             tr.addr = item.addr;
//             tr.data = item.data;
//             expected_queue.push_back(tr);
//             compare_transactions();
//         end
//     endtask

//     virtual task receive_actual();
//         mem_item item;
//         mem_item tr;

//         forever begin
//             actual_fifo.get(item);

//             if (item.wr_en)
//                 continue;

//             tr = mem_item::type_id::create("actual");
//             tr.addr = item.addr;
//             tr.data = item.data;
//             actual_queue.push_back(tr);
//             compare_transactions();
//         end
//     endtask

//     virtual task run_phase(uvm_phase phase);
//         super.run_phase(phase);
//         fork
//             receive_expected();
//             receive_actual();
//         join_none
//     endtask

//     // Check pending transactions
//     virtual function void check_phase(uvm_phase phase);
//         super.check_phase(phase);

//         if (expected_queue.size() != 0 || actual_queue.size() != 0)
//             `uvm_error("SCB", "Unmatched transactions")

//         if (match_count + mismatch_count == 0)
//             `uvm_warning("SCB", "No comparisons performed")
//     endfunction

//     // Final report
//     virtual function void report_phase(uvm_phase phase);
//         super.report_phase(phase);
//         `uvm_info("SCB", $sformatf( "\nSCOREBOARD SUMMARY\nMatches: %0d\nMismatches: %0d\nTotal: %0d",
//                 match_count, mismatch_count, match_count + mismatch_count), UVM_LOW)
//     endfunction

//     // Compare expected and actual transactions
//     virtual function void compare_transactions();
//         mem_item exp;
//         mem_item act;
//         while (expected_queue.size() > 0 && actual_queue.size() > 0) begin
//             exp = expected_queue.pop_front();
//             act = actual_queue.pop_front();

//             if (exp.addr !== act.addr || exp.data !== act.data || $isunknown(act.data)) begin
//                 mismatch_count++;
//                 `uvm_error("SCB", $sformatf( "FAIL: exp_addr=%0d act_addr=%0d expected=%08h actual=%08h",
//                         exp.addr, act.addr, exp.data, act.data))
//             end
//             else begin
//                 match_count++;
//                 `uvm_info("SCB", $sformatf( "PASS: addr=%0d data=%08h", act.addr, act.data), UVM_NONE)
//             end
//         end
//     endfunction
// endclass

/*
// Versao 1: uvm_analysis_imp

`uvm_analysis_imp_decl(_expected)
`uvm_analysis_imp_decl(_actual)

class minisoc_scb extends uvm_scoreboard;
    `uvm_component_utils(minisoc_scb)

    uvm_analysis_imp_expected #(mem_item, minisoc_scb) expected_imp;
    uvm_analysis_imp_actual   #(mem_item, minisoc_scb) actual_imp;

    mem_item expected_queue[$];
    mem_item actual_queue[$];

    int unsigned match_count;
    int unsigned mismatch_count;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        expected_imp = new("expected_imp", this);
        actual_imp   = new("actual_imp", this);
    endfunction

    virtual function void write_expected(mem_item item);
        mem_item tr;
        tr = mem_item::type_id::create("expected");
        tr.addr = item.addr;
        tr.data = item.data;
        expected_queue.push_back(tr);
        compare_transactions();
    endfunction

    virtual function void write_actual(mem_item item);
        mem_item tr;
        if (item.wr_en)
            return;
        tr = mem_item::type_id::create("actual");
        tr.addr = item.addr;
        tr.data = item.data;
        actual_queue.push_back(tr);
        compare_transactions();
    endfunction

    virtual function void compare_transactions();
        mem_item exp;
        mem_item act;
        while (expected_queue.size() > 0 && actual_queue.size() > 0) begin
            exp = expected_queue.pop_front();
            act = actual_queue.pop_front();
        end
    endfunction
endclass
*/

// Versao 2: uvm_tlm_analysis_fifo
// Implementacao ativa. O analysis_export recebe write() e run_phase usa get().

/*
// Versao 3: uvm_fifo.

`uvm_analysis_imp_decl(_expected_fifo)
`uvm_analysis_imp_decl(_actual_fifo)

class minisoc_scb extends uvm_scoreboard;
    `uvm_component_utils(minisoc_scb)

    uvm_analysis_imp_expected_fifo #(mem_item, minisoc_scb) expected_imp;
    uvm_analysis_imp_actual_fifo   #(mem_item, minisoc_scb) actual_imp;

    uvm_fifo #(mem_item) expected_fifo;
    uvm_fifo #(mem_item) actual_fifo;

    mem_item expected_queue[$];
    mem_item actual_queue[$];

    int unsigned match_count;
    int unsigned mismatch_count;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        expected_imp = new("expected_imp", this);
        actual_imp   = new("actual_imp", this);
        expected_fifo = new("expected_fifo", this);
        actual_fifo   = new("actual_fifo", this);
    endfunction

    virtual function void write_expected_fifo(mem_item item);
        void'(expected_fifo.try_put(item));
    endfunction

    virtual function void write_actual_fifo(mem_item item);
        if (!item.wr_en)
            void'(actual_fifo.try_put(item));
    endfunction

    virtual task receive_expected();
        mem_item item;
        forever begin
            expected_fifo.get(item);
            expected_queue.push_back(item);
            compare_transactions();
        end
    endtask

    virtual task receive_actual();
        mem_item item;
        forever begin
            actual_fifo.get(item);
            actual_queue.push_back(item);
            compare_transactions();
        end
    endtask

    virtual task run_phase(uvm_phase phase);
        super.run_phase(phase);
        fork
            receive_expected();
            receive_actual();
        join_none
    endtask

    virtual function void compare_transactions();
        mem_item exp;
        mem_item act;

        while (expected_queue.size() > 0 &&
               actual_queue.size() > 0) begin
            exp = expected_queue.pop_front();
            act = actual_queue.pop_front();

            if (exp.addr !== act.addr ||
                exp.data !== act.data ||
                $isunknown(act.data)) begin
                mismatch_count++;
                `uvm_error("SCB", $sformatf(
                    "FAIL: exp_addr=%0d act_addr=%0d expected=%08h actual=%08h",
                    exp.addr, act.addr, exp.data, act.data))
            end
            else begin
                match_count++;
                `uvm_info("SCB",
                    $sformatf("PASS: addr=%0d data=%08h",
                        act.addr, act.data),
                    UVM_NONE)
            end
        end
    endfunction

    virtual function void check_phase(uvm_phase phase);
        super.check_phase(phase);

        if (expected_queue.size() != 0 ||
            actual_queue.size() != 0)
            `uvm_error("SCB", "Unmatched transactions")

        if (match_count + mismatch_count == 0)
            `uvm_warning("SCB", "No comparisons performed")
    endfunction

    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("SCB",
            $sformatf(
                "\nSCOREBOARD SUMMARY\nMatches: %0d\nMismatches: %0d\nTotal: %0d",
                match_count,
                mismatch_count,
                match_count + mismatch_count),
            UVM_LOW)
    endfunction
endclass
*/
