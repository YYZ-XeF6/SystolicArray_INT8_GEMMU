`include "defines.sv"

`ifdef DATA_BUFFER
module data_buffer
(
	input                                               clk,
	input                                               rst,

	input           [`ADDR_WIDTH-1:0]                   addr_i,
	input                                               write_en_i,
	input           [`DATA_WIDTH-1:0]                   data_i,

	`ifndef DATA_IDX
	input           [`COLUMN_SIZE-1:0]                   output_col_idx_i,
	`endif

	input                                               write_complete_i,
	output  logic   [`DATA_WIDTH-1:0]                   data_o [`ROW_SIZE-1:0]
);

reg [`DATA_WIDTH-1:0] data_mem[`COLUMN_SIZE-1:0];

always_ff @(posedge clk) begin
	if (rst) begin : reset
		for (integer c = 0; c < `COLUMN_SIZE; c = c + 1) begin
			data_mem[c] <= `DATA_WIDTH'b0;
		end
	end
	else if (write_en_i) begin : write
		data_mem[addr_i[`ADDR_WIDTH/2-1:0]] <= data_i;
	end
end

wire [`COLUMN_SIZE-1:0] output_col_idx;

`ifdef DATA_IDX
reg [1:0] timer;

always_ff @(posedge clk) begin
	if (rst) begin
		timer <= 2'b0;
	end
	else begin
		timer <= timer + 1'b1;
	end
end

wire cnt_en = timer == 2'b00;

ring_cnt u_col_idx #(
	.size(`COLUMN_SIZE)
) (
	.clk(clk),
	.rst(rst),
	.enable(cnt_en),
	.set_en(write_complete_i),
	.set(`COLUMN_SIZE'b1),
	.cnt(output_col_idx)
);

`else
assign output_col_idx = output_col_idx_i;
`endif

always_comb begin : read
	for (int r = 0; r < `ROW_SIZE; r = r + 1) begin
		data_o[r] = '0;
	end

	for (int c = 0; c < `COLUMN_SIZE; c = c + 1) begin
		if (output_col_idx[c]) begin
			for (int r = 0; r < `ROW_SIZE; r = r + 1) begin
				data_o[r] = data_mem[c];
			end
		end
	end
end

endmodule

`else

module data_buffer
(
	input                                               clk,
	input                                               rst,

	input           [`ADDR_WIDTH-1:0]                   addr_i,
	input                                               write_en_i,
	input           [`DATA_WIDTH-1:0]                   data_i,

	`ifndef DATA_IDX
	input           [`COLUMN_SIZE-1:0]                   output_col_idx_i,
	`endif

	input                                               write_complete_i,
	output  logic   [`DATA_WIDTH-1:0]                   data_o [`ROW_SIZE-1:0]
);

reg [`DATA_WIDTH-1:0] data_mem[`ROW_SIZE-1:0][`COLUMN_SIZE-1:0];

always_ff @(posedge clk) begin
	if (rst) begin : reset
		for (integer r = 0; r < `ROW_SIZE; r = r + 1) begin
			for (integer c = 0; c < `COLUMN_SIZE; c = c + 1) begin
				data_mem[r][c] <= `DATA_WIDTH'b0;
			end
		end
	end
	else if(write_en_i) begin : write
		data_mem[addr_i[`ADDR_WIDTH-1:`ADDR_WIDTH/2]][addr_i[`ADDR_WIDTH/2-1:0]] <= data_i;
	end
end

wire [`COLUMN_SIZE-1:0] output_col_idx;

`ifdef DATA_IDX
reg [1:0] timer;

always_ff @(posedge clk) begin
	if (rst) begin
		timer <= 2'b0;
	end
	else begin
		timer <= timer + 1'b1;
	end
end

wire cnt_en = timer == 2'b00;

ring_cnt u_col_idx #(
	.size(`COLUMN_SIZE)
) (
	.clk(clk),
	.rst(rst),
	.enable(cnt_en),
	.set_en(write_complete_i),
	.set(`COLUMN_SIZE'b1),
	.cnt(output_col_idx)
);

`else
assign output_col_idx = output_col_idx_i;
`endif

always_comb begin : read
	for (int r = 0; r < `ROW_SIZE; r = r + 1) begin
		data_o[r] = '0;
	end

	for (int c = 0; c < `COLUMN_SIZE; c = c + 1) begin
		if (output_col_idx[c]) begin
			for (int r = 0; r < `ROW_SIZE; r = r + 1) begin
				data_o[r] = data_mem[r][c];
			end
		end
	end
end

endmodule

`endif