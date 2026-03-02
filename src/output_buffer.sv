module output_buffer (
    input clk,
    input rst,

    input wen,
    input [1:0]w_state,
    input [17:0]w_data_i1,
    input [17:0]w_data_i2,
    input [17:0]w_data_i3,
    input [17:0]w_data_i4,

    input [1:0]r_row_i,
    input [1:0]r_column_i,
    output [17:0]r_data_o,

    input [7:0]id_i,
    input id_wen;
    output [7:0]id_o,

    input calculate_complete,
    input output_complete,
    output logic weight_valid
);

logic [7:0] id;

logic [17:0] reg_array [0:3][0:3];

always_ff @( posedge clk ) begin
    if(rst)begin
        id <= 8'b0;
    end
    else if(id_wen)begin
        id <= id_i;
    end
    else if(output_complete)begin
        id <= 8'b0;
    end
end

always_ff @( posedge clk ) begin
    if(rst)begin
        weight_valid <= 0;
    end
    else begin
        if(calculate_complete)begin
            weight_valid <= 1;
        end
        else if(output_complete)begin
            weight_valid <= 0;
        end
    end
end
    
always @(posedge clk) begin
    if(rst)begin
        for (integer i = 0; i <= 3; i = i + 1) begin
            for (integer j = 0; j <= 3; j = j + 1) begin
                reg_array[i][j] = 18'b0;
            end            
        end
    end
    else if(wen) begin
        case (w_state)
            2'b00: begin
                reg_array[0][0] <= w_data_i1;
                reg_array[3][1] <= w_data_i2;
                reg_array[2][2] <= w_data_i3;
                reg_array[1][3] <= w_data_i4;
            end
            2'b01: begin
                reg_array[1][0] <= w_data_i1;
                reg_array[0][1] <= w_data_i2;
                reg_array[3][2] <= w_data_i3;
                reg_array[2][3] <= w_data_i4;
            end
            2'b10: begin
                reg_array[2][0] <= w_data_i1;
                reg_array[1][1] <= w_data_i2;
                reg_array[0][2] <= w_data_i3;
                reg_array[3][3] <= w_data_i4;
            end
            2'b11: begin
                reg_array[3][0] <= w_data_i1;
                reg_array[2][1] <= w_data_i2;
                reg_array[1][2] <= w_data_i3;
                reg_array[0][3] <= w_data_i4;
            end
            default: ;
        endcase
    end
end

assign r_data_o = reg_array[r_row_i][r_column_i];

endmodule