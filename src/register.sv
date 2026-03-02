module reg_array(
    input clk,
    input rst,

    input [1:0] row_idx_i,
    input [1:0] column_idx_i,
    input wen,
    input [7:0] data_i,
    
    input [1:0]r_row_i,
    input [1:0]r_column_i,
    output [7:0]r_data_o
);

logic [7:0] register[0:3][0:3];

always @(posedge clk) begin
    if(rst)begin
        for (integer i = 0; i <= 3; i = i + 1) begin
            for (integer j = 0; j <= 3; j = j + 1) begin
                register[i][j] = 8'b0;
            end            
        end
    end
    else if(wen) begin
        register[w_row_i][w_column_i] = w_data_i;
    end
end

assign r_data_o = register[r_row_i][r_column_i];


endmodule