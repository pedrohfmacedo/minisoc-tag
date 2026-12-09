class minisoc_cbc_sequence extends minisoc_aes_base_sequence;
	`uvm_object_utils(minisoc_cbc_sequence)

	localparam bit [127:0] KEY = 128'h2B7E151628AED2A6ABF7158809CF4F3C;
	localparam bit [127:0] IV = 128'h000102030405060708090A0B0C0D0E0F;
	localparam bit [127:0] PLAINTEXT_0 = 128'h6BC1BEE22E409F96E93D7E117393172A;
	localparam bit [127:0] PLAINTEXT_1 = 128'hAE2D8A571E03AC9C9EB76FAC45AF8E51;
	localparam bit [127:0] CIPHERTEXT_0 = 128'h7649ABAC8119B246CEE98E9B12E9197D;
	localparam bit [127:0] CIPHERTEXT_1 = 128'h5086CB9B507219EE95DB113A917678B2;

	function new(string name = "minisoc_cbc_sequence");
		super.new(name);
	endfunction

	virtual task body();
		run_two_block_known_vector(
			"CBC", AES_CBC, KEY, IV, '0,
			PLAINTEXT_0, PLAINTEXT_1, CIPHERTEXT_0, CIPHERTEXT_1
		);
	endtask
endclass
