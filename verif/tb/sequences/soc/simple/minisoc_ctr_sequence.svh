class minisoc_ctr_sequence extends minisoc_aes_base_sequence;
	`uvm_object_utils(minisoc_ctr_sequence)

	localparam bit [127:0] KEY = 128'h2B7E151628AED2A6ABF7158809CF4F3C;
	localparam bit [127:0] INITIAL_COUNTER = 128'hF0F1F2F3F4F5F6F7F8F9FAFBFCFDFEFF;
	localparam bit [127:0] PLAINTEXT_0 = 128'h6BC1BEE22E409F96E93D7E117393172A;
	localparam bit [127:0] PLAINTEXT_1 = 128'hAE2D8A571E03AC9C9EB76FAC45AF8E51;
	localparam bit [127:0] CIPHERTEXT_0 = 128'h874D6191B620E3261BEF6864990DB6CE;
	localparam bit [127:0] CIPHERTEXT_1 = 128'h9806F66B7970FDFF8617187BB9FFFDFF;

	function new(string name = "minisoc_ctr_sequence");
		super.new(name);
	endfunction

	virtual task body();
		run_two_block_known_vector(
			"CTR", AES_CTR, KEY,
			{INITIAL_COUNTER[127:64], 64'b0}, INITIAL_COUNTER[63:0],
			PLAINTEXT_0, PLAINTEXT_1, CIPHERTEXT_0, CIPHERTEXT_1
		);
	endtask
endclass
