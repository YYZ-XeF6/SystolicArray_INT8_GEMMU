`include "defines.sv"

module reg_array #(
    parameter   row_size        =   `ROW_SIZE,
    parameter   column_size     =   `COLUMN_SIZE,
    parameter   addr_width      =   `ADDR_WIDTH,
    parameter   data_width      =   `DATA_WIDTH
) (
    input                                   clk,
    input                                   rst,

    input           [data_width-1:0]        data_i,
    input                                   wen_i,
    input           [addr_width-1:0]        w_addr_i,
    input           [addr_width-1:0]        r_addr_i,

    output          [data_width-1:0]        data_o
);
    
reg [data_width-1:0] reg_array [row_size-1:0][column_size-1:0];

always_ff @(posedge clk) begin
    if (rst) begin : reset
        for (integer i = 0; i < row_size; i = i + 1) begin
            for (integer j = 0; j < column_size; j = j + 1) begin
                reg_array[i][j] <= '0;
            end
        end
    end
    else if (wen_i) begin : write
        reg_array[addr_i[addr_width-1:addr_width/2]][addr_i[addr_width/2-1:0]] <= data_i;
    end
end

assign data_o = reg_array[r_addr_i[addr_width-1:addr_width/2]][r_addr_i[addr_width/2-1:0]];

endmodule