class minisoc_multiple_ecb_sequence extends minisoc_aes_base_sequence;
	`uvm_object_utils(minisoc_multiple_ecb_sequence)

	localparam bit [127:0] KEY = 128'h2B7E151628AED2A6ABF7158809CF4F3C;
	localparam bit [127:0] PLAINTEXT_0 = 128'h6BC1BEE22E409F96E93D7E117393172A;
	localparam bit [127:0] PLAINTEXT_1 = 128'hAE2D8A571E03AC9C9EB76FAC45AF8E51;
	localparam bit [127:0] CIPHERTEXT_0 = 128'h3AD77BB40D7A3660A89ECAF32466EF97;
	localparam bit [127:0] CIPHERTEXT_1 = 128'hF5D3D58503B9699DE785895A96FDBAAF;

	function new(string name = "minisoc_multiple_ecb_sequence");
		super.new(name);
	endfunction

	virtual task body();
		int unsigned num_blocks;

		num_blocks = 2;
		void'($value$plusargs("AES_NUM_BLOCKS=%d", num_blocks));

		run_repeating_ecb_known_vector(
			num_blocks,
			KEY,
			PLAINTEXT_0,
			PLAINTEXT_1,
			CIPHERTEXT_0,
			CIPHERTEXT_1
		);
	endtask
endclass
