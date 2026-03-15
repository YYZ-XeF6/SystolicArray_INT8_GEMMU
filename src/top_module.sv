module top_module (
    input clk,
    input rst,
    input [1:0] id_i,
    input inst_i,
    input [7:0] data_i,

    output logic [7:0] result_o,
    output logic valid_o
);

    // ctrl module wire declarations
    logic [1:0] ctrl_id_o;
    logic [7:0] ctrl_data_o;
    logic [1:0] ctrl_data_addr_o;
    logic ctrl_data_we_o;
    logic ctrl_data_valid_o;
    logic [7:0] ctrl_weight_o;
    logic [3:0] ctrl_w_addr_o;
    logic ctrl_weight_we_o;
    logic ctrl_weight_req_o;
    logic ctrl_flush_o;

    // Instantiate ctrl module
    ctrl u_ctrl (
        .clk(clk),
        .rst(rst),
        .id_i(id_i),
        .input_i(data_i),
        .inst_i(inst_i),

        .id_o(ctrl_id_o),
        .data_o(ctrl_data_o),
        .data_addr_o(ctrl_data_addr_o),
        .data_we_o(ctrl_data_we_o),
        .data_valid_o(ctrl_data_valid_o),

        .weight_o(ctrl_weight_o),
        .weight_addr_o(ctrl_w_addr_o),
        .weight_we_o(ctrl_weight_we_o),
        .weight_req_o(ctrl_weight_req_o),

        .flush_o(ctrl_flush_o)
    );

    // Instantiate data_buffer module
    data_buffer u_data_buffer (
        .clk(clk),
        .rst(rst),
        .id_i(ctrl_id_o),
        .valid_i(ctrl_valid_o),
        .addr_i(ctrl_data_addr_o),
        .write_en_i(ctrl_data_we_o),
        .data_i(ctrl_data_o),

        .data_o(data_data_o),
        .id_o(data_id_o),
        .valid_o(data_valid_o)
    );

    // Instantiate weight_buffer module
    weight_buffer u_weight_buffer (
        .clk(clk),
        .rst(rst),
        .read_req_i(ctrl_weight_req_o),
        .r_addr_i(ctrl_w_addr_o),
        .w_addr_i(ctrl_w_addr_o),
        .write_en_i(ctrl_weight_we_o),
        .weight_i(ctrl_weight_o),

        .weight_o(weight_weight_o),
        .id_o(weight_id_o),
        .valid_o(weighr_valid_o)
    );

    // Instantiate output_buffer module
    output_buffer u_output_buffer (
        .clk(clk),
        .rst(rst),
        .data_i(ob_data_i),
        .valid_i(ob_valid_i),
        .id_i(ob_id_i),
        .result_o(result_o),
        .result_valid_o(ob_result_valid_o),
        .id_o(ob_id_o)
    );

    assign valid_o = ob_result_valid_o;

endmodule