class minisoc_pcbc_sequence extends minisoc_aes_base_sequence;
	`uvm_object_utils(minisoc_pcbc_sequence)

	localparam bit [127:0] KEY = 128'h2B7E151628AED2A6ABF7158809CF4F3C;
	localparam bit [127:0] IV = 128'h000102030405060708090A0B0C0D0E0F;
	localparam bit [127:0] PLAINTEXT_0 = 128'h6BC1BEE22E409F96E93D7E117393172A;
	localparam bit [127:0] PLAINTEXT_1 = 128'hAE2D8A571E03AC9C9EB76FAC45AF8E51;
	localparam bit [127:0] CIPHERTEXT_0 = 128'h7649ABAC8119B246CEE98E9B12E9197D;
	localparam bit [127:0] CIPHERTEXT_1 = 128'h9E8BAFF12AD5270A0D1EEF93D7037994;

	function new(string name = "minisoc_pcbc_sequence");
		super.new(name);
	endfunction

	virtual task body();
		run_two_block_known_vector(
			"PCBC", AES_PCBC, KEY, IV, '0,
			PLAINTEXT_0, PLAINTEXT_1, CIPHERTEXT_0, CIPHERTEXT_1
		);
	endtask
endclass
