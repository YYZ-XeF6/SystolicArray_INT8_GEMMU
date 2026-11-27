module top_module (
    input clk,
    input rst,
    input [1:0] id_i,
    input inst_i,
    input [7:0] data_i,

    output logic [17:0] result_o,
    output logic valid_o,
    output logic [1:0] id_o
);

    // ctrl module wire declarations
    logic [1:0] ctrl_id_o;
    logic [7:0] ctrl_data_o;
    logic [1:0] ctrl_data_addr_o;
    logic ctrl_data_we_o;
    logic ctrl_data_valid_o;
    logic [7:0] ctrl_weight_o;
    logic [3:0] ctrl_weight_w_addr_o;
    logic ctrl_weight_we_o;
    logic [1:0] ctrl_weight_r_addr_o;
    logic ctrl_flush_o;

    // data & weight buffer wires
    logic [7:0] data_data_o [3:0];
    logic [1:0] data_id_o;
    logic data_valid_o;

    logic [7:0] weight_weight_o [3:0];
    logic weight_valid_o;

    // systolic array wires
    logic [31:0] sa_data_i;
    logic [31:0] sa_weight_i;
    logic [1:0] sa_id_i;
    logic sa_data_valid;
    logic sa_weight_valid;

    logic [17:0] sa_result_o [3:0][3:0];
    logic sa_result_enable [3:0][3:0];
    logic [1:0] sa_id_o_array [3:0][3:0];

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
        .weight_addr_o(ctrl_weight_w_addr_o),
        .weight_we_o(ctrl_weight_we_o),
        .weight_r_addr_o(ctrl_weight_r_addr_o),

        .flush_o(ctrl_flush_o)
    );

    // Instantiate data_buffer module
    data_buffer u_data_buffer (
        .clk(clk),
        .rst(rst),
        .flush_i(ctrl_flush_o),
        
        .id_i(ctrl_id_o),
        .valid_i(ctrl_data_valid_o),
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
        .r_addr_i(ctrl_weight_r_addr_o),
        .w_addr_i(ctrl_weight_w_addr_o),
        .write_en_i(ctrl_weight_we_o),
        .weight_i(ctrl_weight_o),

        .weight_o(weight_weight_o),
        .valid_o(weight_valid_o)
    );

    // Systolic array external signals
    assign sa_data_i = {data_data_o[3], data_data_o[2], data_data_o[1], data_data_o[0]};
    assign sa_weight_i = {weight_weight_o[3], weight_weight_o[2], weight_weight_o[1], weight_weight_o[0]};
    assign sa_id_i = data_id_o;
    assign sa_data_valid = data_valid_o;
    assign sa_weight_valid = weight_valid_o;

    // Instantiate systolic_array module
    systolic_array u_systolic_array (
        .clk(clk),
        .rst(rst),
        .flush_i(ctrl_flush_o),

        .data_i(sa_data_i),
        .weight_i(sa_weight_i),
        .data_valid(sa_data_valid),
        .weight_valid(sa_weight_valid),
        .id(sa_id_i),

        .sa_result_o(sa_result_o),
        .sa_result_enable(sa_result_enable),
        .id_o_array(sa_id_o_array)
    );

    // output_buffer local wires
    logic ob_result_valid_o;
    logic [1:0] ob_id_o;

    // Instantiate output_buffer module
    output_buffer u_output_buffer (
        .clk(clk),
        .rst(rst),
        .flush_i(ctrl_flush_o),
        
        .data_i(sa_result_o),
        .valid_i(sa_result_enable),
        .id_i(sa_id_o_array),
        .result_o(result_o),
        .result_valid_o(ob_result_valid_o),
        .id_o(ob_id_o)
    );

    assign valid_o = ob_result_valid_o;
    assign id_o = ob_id_o;

endmodule
