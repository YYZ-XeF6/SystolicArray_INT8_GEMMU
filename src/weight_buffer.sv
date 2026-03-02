`include "defines.sv"

module weight_buffer
(
    input                                   clk,
    input                                   rst,

    input   [`ADDR_WIDTH-1:0]               addr_i,
    input                                   write_en_i,
    input   [`WEIGHT_WIDTH-1:0]             weight_i,
    
    input                                   write_finish,
    input                                   input_start,
    output  [`WEIGHT_WIDTH*`COLUMN_NUM-1:0] weight_o
);

reg [`WEIGHT_WIDTH-1:0] weight_mem[`ROW_NUM-1:0][`COLUMN_NUM-1:0];

always_ff @(posedge clk) begin
    if (rst) begin : reset
        for (integer i = 0; i < `ROW_NUM; i = i + 1) begin
            for (integer j = 0; j < `COLUMN_NUM; j = j + 1) begin
                weight_mem[i][j] <= `WEIGHT_WIDTH'b0;
            end
        end
    end
    else if(write_en_i) begin : write
        weight_mem[addr_i[`ADDR_WIDTH-1:`ADDR_WIDTH/2]][addr_i[`ADDR_WIDTH/2-1:0]] <= weight_i;
    end
end

assign weight_o = {};
    
endmodule