module weight_buffer (
    input clk,
    input rst,

    input [1:0]w_row_i,
    input [1:0]w_column_i,
    input wen,
    input [7:0]w_data_i,
    
    input [1:0]r_row_i,
    input [1:0]r_column_i,
    output [7:0]r_data_o,

    input input_complete,
    input input_start,
    output logic weight_valid
);

always_ff @( posedge clk ) begin
    if(rst)begin
        weight_valid <= 0;
    end
    else begin
        if(input_complete)begin
            weight_valid <= 1;
        end
        else if(input_start)begin
            weight_valid <= 0;
        end
    end
end


weight_register register(
    clk(clk),
    rst(rst),

    w_row_i(w_row_i),
    w_column_i(w_column_i),
    wen(wen),
    w_data_i(w_data_i),
    
    r_row_i(r_row_i),
    r_column_i(r_column_i),
    r_data_o(r_data_o)
);

    
endmodule