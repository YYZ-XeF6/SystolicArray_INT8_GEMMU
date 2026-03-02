`include "gemmu_defines.sv"

module data_buffer (
    input clk,
    input rst,

    input wen,
    input [1:0]w_row_i,
    input [1:0]w_column_i,
    input [7:0]w_data_i,
    
    input [1:0]r_row_i,
    input [1:0]r_column_i,
    output [7:0]r_data_o,

    input [7:0]id_i,
    input id_wen,
    output [7:0]id_o,

    input input_complete,
    input calculate_complete,
    input disable,
    output logic data_valid
);

logic [7:0] id;

always_ff @( posedge clk ) begin
    if(rst)begin
        id <= 8'b0;
    end
    else if(id_wen)begin
        id <= id_i;
    end
    else if(calculate_complete)begin
        id <= 8'b0;
    end 
    else if(disable)begin
        id <= 8'b0;
    end
end

always_ff @( posedge clk ) begin
    if(rst)begin
        data_valid <= 0;
    end
    else begin
        if(input_complete)begin
            data_valid <= 1;
        end
        else if(calculate_complete)begin
            data_valid <= 0;
        end
        else if(disable)begin
            data_valid <= 0;     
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

`ifdef DATA_BUFFER

`else

`endif