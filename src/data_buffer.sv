// 1x4 data buffer: accepts one element per cycle and
// writes it to the row selected by addr_i.
// After all four rows become valid, it outputs one full
// column on data_o[0..3] at that clock edge.
// It also outputs the corresponding id_o, pulses valid_o for
// one cycle, then clears internal valid state.

module data_buffer
(
	input                                   clk,
	input                                   rst,

	// task id, 00 for invalid/idle, 01-11 for valid tasks
	input			[1:0]					id_i,
	input     								valid_i,

	input           [1:0]                   addr_i,

	input                                   write_en_i,
	input           [7:0]                   data_i,
	
	output logic	[7:0]                   data_o [3:0],
	output logic    [1:0]                   id_o,
	output logic                            valid_o
);

	// valid_q[i] = 1 means row i data is ready.
	logic [3:0] valid_q;
	// Next-state valid bits (combinational).
	logic [3:0] valid_nxt;
	// Column cache storing 4 row elements.
	logic [7:0] reg_array [3:0];
	// Next-state column cache (combinational).
	logic [7:0] reg_array_nxt [3:0];
	// Hold counter for valid_o high window: 3->2->1->0 (with trigger cycle totals 4 cycles).
	logic [1:0] hold_cnt_q;

	// Combinational next-state logic.
	// If write_en_i && valid_i, write data_i into row addr_i and set that row valid.
	always_comb begin
		valid_nxt = valid_q;
		for (integer i = 0; i < 4; i = i + 1) begin
			reg_array_nxt[i] = reg_array[i];
		end
		if (write_en_i && valid_i) begin
			reg_array_nxt[addr_i] = data_i;
			valid_nxt[addr_i] = 1'b1;
		end
	end

	// Sequential logic: commit state on rising edge.
	// Flush condition: write_en_i && valid_i && (&valid_nxt)
	// This means all four rows are valid after the current write,
	// so output the full column immediately
	// and generate a one-cycle valid_o pulse.
	always_ff @(posedge clk) begin
		if (rst) begin : reset
			for (integer i = 0; i < 4; i = i + 1) begin
				reg_array[i] <= '0;
				data_o[i] <= '0;
			end
			id_o <= '0;
			valid_o <= 1'b0;
			valid_q <= '0;
			hold_cnt_q <= '0;
		end
		else begin : hold
			for (integer i = 0; i < 4; i = i + 1) begin
				reg_array[i] <= reg_array_nxt[i];
			end

			// Four valids collected: output full column and id, pulse valid_o for 1 cycle, then clear valid_q.
			if (write_en_i && valid_i && (&valid_nxt)) begin : flush_column
				for (integer i = 0; i < 4; i = i + 1) begin
					data_o[i] <= reg_array_nxt[i];
				end
				id_o <= id_i;
				valid_o <= 1'b1;
				valid_q <= '0;
				hold_cnt_q <= 2'd3;
			end
			else begin
				// Not full yet: keep accumulating; outputs hold; valid_o stays low.
				valid_q <= valid_nxt;
				id_o <= id_o;
				if (hold_cnt_q != 2'd0) begin
					valid_o <= 1'b1;
					hold_cnt_q <= hold_cnt_q - 2'd1;
				end
				else begin
					valid_o <= 1'b0;
					hold_cnt_q <= 2'd0;
				end
			end
		end
	end

endmodule