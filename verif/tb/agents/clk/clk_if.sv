interface clk_if;
	timeunit 1ps; timeprecision 1ps;
	logic clk;

	modport driver (
		output clk
	);

	modport monitor (
		input clk
	);
	
endinterface
