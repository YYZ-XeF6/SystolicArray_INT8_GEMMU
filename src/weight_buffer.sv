`include "defines.sv"

module weight_buffer
(
    input                                               clk,
    input                                               rst,

    input           [`ADDR_WIDTH-1:0]                   addr_i,
    input                                               write_en_i,
    input           [`WEIGHT_WIDTH-1:0]                 weight_i,

    `ifndef WEIGHT_IDX
    input           [`ROW_SIZE-1:0]                     output_row_idx_i,
    `endif
    
    input                                               write_complete_i,
    output  logic   [`WEIGHT_WIDTH-1:0]                 weight_o [`COLUMN_SIZE-1:0]
);

reg [`WEIGHT_WIDTH-1:0] weight_mem[`ROW_SIZE-1:0][`COLUMN_SIZE-1:0];

always_ff @(posedge clk) begin
    if (rst) begin : reset
        for (integer i = 0; i < `ROW_SIZE; i = i + 1) begin
            for (integer j = 0; j < `COLUMN_SIZE; j = j + 1) begin
                weight_mem[i][j] <= `WEIGHT_WIDTH'b0;
            end
        end
    end
    else if(write_en_i) begin : write
        weight_mem[addr_i[`ADDR_WIDTH-1:`ADDR_WIDTH/2]][addr_i[`ADDR_WIDTH/2-1:0]] <= weight_i;
    end
end

wire [`ROW_SIZE-1:0] output_row_idx;

`ifdef WEIGHT_IDX
reg [`SIZE_LOG-1:0] timer;

always_ff @(posedge clk) begin
    if (rst) begin
        timer <= `SIZE_LOG'b0;
    end
    else begin
        timer <= timer + 1'b1;
    end
end

wire cnt_en = timer == `SIZE_LOG'b0;

ring_cnt u_row_idx #(
    .size(`SIZE)
) (
    .clk(clk),
    .rst(rst),
    .enable(cnt_en),
    .set_en(write_complete_i),
    .set(`SIZE'b1),
    .cnt(output_row_idx)
);

`else
assign output_row_idx = output_row_idx_i;
`endif

always_comb begin : read
    for (int c = 0; c < `COLUMN_SIZE; c = c + 1) begin
        weight_o[c] = '0;
    end
    for (int r = 0; r < `ROW_SIZE; r = r + 1) begin
        if (output_row_idx[r]) begin
            for (int c = 0; c < `COLUMN_SIZE; c = c + 1) begin
                weight_o[c] = weight_mem[r][c];
            end
        end
    end
end
    
endmodule