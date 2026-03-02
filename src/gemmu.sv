module gemmu (
    input clk,
    input rst,
    input [7:0]data_i,
    input start
);

// 输入部分连接线
logic weight_wen;
logic [1:0]data_wen;
logic [7:0]w_data;
logic [1:0]w_col;
logic [1:0]w_row;
logic weight_valid;
logic data_valid;
logic weight_input_complete;
logic [1:0]data_input_complete;
logic weight_input_start;
logic [7:0]w_id;
logic [1:0]data_id_wen;

//输出部分连接线（输出还没写）
logic [7:0]r_data;
logic [1:0]r_col;
logic [1:0]r_row;
logic [7:0]r_id;
    
input input (
    .clk(clk),
    .rst(rst),
    .data_i(data_i),
    .start(start),

    .weight_wen(weight_wen),
    .data_wen(data_wen),

    .data_o(w_data),
    .col(w_col),
    .row(w_row),

    .weight_valid(weight_valid),
    .data_valid(data_valid),
    .weight_input_complete(weight_input_complete),
    .data_input_complete(data_input_complete),
    .weight_input_start(weight_input_start),

    .id_o(w_id),
    .data_id_wen(data_id_wen),
);

weight_buffer weight(
    .clk(clk),
    .rst(rst),

    .w_row_i(w_row),
    .w_column_i(w_col),
    .wen(weight_wen),
    .w_data_i(w_data),
    
    .r_row_i(r_row),
    .r_column_i(r_col),
    .r_data_o(r_data),

    .input_complete(weight_input_complete),
    .input_start(weight_input_start),
    .weight_valid(weight_valid)
);

data_buffer data0(
    .clk(clk),
    .rst(rst),

    .wen(data_wen[0]),
    .w_row_i(w_row),
    .w_column_i(w_col),
    .w_data_i(w_data),
    
    .r_row_i(r_row),
    .r_column_i(r_column_i),
    .r_data_o(r_data),

    .id_i(w_id),
    .id_wen(data_id_wen[0]),
    .id_o(r_id),

    .input_complete(data_input_complete[0]),
    .calculate_complete(),
    .disable(weight_input_start),
    .data_valid(data_valid[0])
);

data_buffer data1(
    .clk(clk),
    .rst(rst),

    .wen(data_wen[1]),
    .w_row_i(w_row),
    .w_column_i(w_col),
    .w_data_i(w_data),
    
    .r_row_i(r_row),
    .r_column_i(r_column_i),
    .r_data_o(r_data),

    .id_i(w_id),
    .id_wen(data_id_wen[1]),
    .id_o(r_id),

    .input_complete(data_input_complete[1]),
    .calculate_complete(),
    .disable(weight_input_start),
    .data_valid(data_valid[1])
);

endmodule