// 1x4 data buffer: accepts one element per cycle and
// writes it to the row selected by addr_i.
// After all four rows become valid, it outputs one full
// column on data_result[0..3] at that clock edge.
// It also outputs the corresponding id_o, pulses valid_result for
// one cycle, then clears internal valid state.

module data_buffer
(
	input                                   clk,
	input                                   rst,
	input								   	flush_i,

	// task id, 00 for invalid/idle, 01-11 for valid tasks
	input			[1:0]					id_i,
	input       							valid_i,

	input           [1:0]                   addr_i,

	input                                   write_en_i,
	input           [7:0]                   data_i,
	
	output      	[7:0]                   data_o [3:0],
	output logic    [1:0]                   id_o,
	output                                  valid_o
);

	// valid_q[i] = 1 means row i data is ready.
	logic [3:0] valid_q;
	// Next-state valid bits (combinational).
	logic [3:0] valid_nxt;
	// Column cache storing 4 row elements.
	logic [7:0] reg_array [3:0];
	// Next-state column cache (combinational).
	logic [7:0] reg_array_nxt [3:0];
	reg [7:0] data_result [3:0]; // Registered output data
	reg valid_result; // Registered output valid

	// Add a register to store id_i for output
	logic [1:0] id_reg;
	logic [1:0] id_nxt; // Next-state logic for id

	// Combinational next-state logic.
	// If write_en_i && valid_i, write data_i into row addr_i and set that row valid.
	always_comb begin
		if (write_en_i && valid_i) begin
			reg_array_nxt[addr_i] = data_i;
			valid_nxt[addr_i] = 1'b1;
			id_nxt = id_i; // Update id_nxt when writing data
		end else begin
			valid_nxt = valid_q;
			id_nxt = id_reg; // Default to holding the current id
			for (integer i = 0; i < 4; i = i + 1) begin
				reg_array_nxt[i] = reg_array[i];
			end
		end
	end

	// Sequential logic: commit state on rising edge.
	// Flush condition: write_en_i && valid_i && (&valid_nxt)
	// This means all four rows are valid after the current write,
	// so output the full column in the same cycle.
	always_ff @(posedge clk) begin
		if (rst || flush_i) begin : reset
			for (integer i = 0; i < 4; i = i + 1) begin
				reg_array[i] <= '0;
				data_result[i] <= '0;
			end
			id_o <= '0;
			id_reg <= '0; // Reset id register
			valid_result <= 1'b0;
			valid_q <= '0;
		end
		else begin : hold
			for (integer i = 0; i < 4; i = i + 1) begin
				reg_array[i] <= reg_array_nxt[i];
			end
			id_reg <= id_nxt; // Commit next-state id

			// Four valids collected: output full column immediately.
			if (write_en_i && valid_i && (&valid_nxt)) begin : flush_column
				// Output full column and id, pulse valid_result for 1 cycle.
				for (integer i = 0; i < 4; i = i + 1) begin
					data_result[i] <= reg_array_nxt[i]; // Use next-state values to ensure immediate update
				end
				id_o <= id_nxt; // Use next-state id to ensure immediate update
				valid_result <= 1'b1;
				valid_q <= '0; // Clear valid state
			end
			else begin
				// Not full yet: keep accumulating; outputs hold; valid_result stays low.
				valid_q <= valid_nxt;
				valid_result <= 1'b0;
				id_o <= '0; // Clear id_o when not valid
				for (integer i = 0; i < 4; i = i + 1) begin
					data_result[i] <= '0; // Clear data_result when not valid
				end
			end
		end
	end

	assign valid_o = (id_o != 2'b00) ? valid_result : 1'b0;
	assign data_o[0] = (id_o != 2'b00) ? data_result[0] : '0;
	assign data_o[1] = (id_o != 2'b00) ? data_result[1] : '0;
	assign data_o[2] = (id_o != 2'b00) ? data_result[2] : '0;
	assign data_o[3] = (id_o != 2'b00) ? data_result[3] : '0;

endmodule