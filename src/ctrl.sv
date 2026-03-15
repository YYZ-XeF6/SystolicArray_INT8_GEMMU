module ctrl (
    input  logic       clk,
    input  logic       rst,
    input  logic       start,
    input  logic [7:0] data_i,

    output logic [17:0] result_o,
    output logic        result_valid_o
);

    // ---------------
    // 连接信号声明
    // ---------------
    // weight_buffer
    logic          weight_write_en;
    logic [3:0]   weight_w_addr;
    logic          weight_read_req;
    logic [3:0]   weight_r_addr;
    logic [7:0]   weight_i;
    logic [1:0]   weight_id;

    wire [7:0]    weight_o [3:0];
    wire [1:0]    weight_id_o;
    wire          weight_valid_o;

    // data_buffer0
    logic          data0_write_en;
    logic [1:0]   data0_addr;
    logic [7:0]   data0_i;
    logic [1:0]   data0_id;
    logic          data0_valid_i;

    wire [7:0]    data0_o [3:0];
    wire [1:0]    data0_id_o;
    wire          data0_valid_o;

    // data_buffer1
    logic          data1_write_en;
    logic [1:0]   data1_addr;
    logic [7:0]   data1_i;
    logic [1:0]   data1_id;
    logic          data1_valid_i;

    wire [7:0]    data1_o [3:0];
    wire [1:0]    data1_id_o;
    wire          data1_valid_o;

    // output_buffer
    wire [17:0]   output_data_i [3:0][3:0];
    wire          output_valid_i [3:0][3:0];

    wire [17:0]   output_result_o;
    wire          output_result_valid_o;

    // ---------------
    // 模块实例化
    // ---------------
    weight_buffer u_weight_buffer (
        .clk(clk),
        .rst(rst),
        .id_i(weight_id),
        .read_req_i(weight_read_req),
        .r_addr_i(weight_r_addr),
        .w_addr_i(weight_w_addr),
        .write_en_i(weight_write_en),
        .weight_i(weight_i),
        .weight_o(weight_o),
        .id_o(weight_id_o),
        .valid_o(weight_valid_o)
    );

    data_buffer u_data_buffer0 (
        .clk(clk),
        .rst(rst),
        .id_i(data0_id),
        .valid_i(data0_valid_i),
        .addr_i(data0_addr),
        .write_en_i(data0_write_en),
        .data_i(data0_i),
        .data_o(data0_o),
        .id_o(data0_id_o),
        .valid_o(data0_valid_o)
    );

    data_buffer u_data_buffer1 (
        .clk(clk),
        .rst(rst),
        .id_i(data1_id),
        .valid_i(data1_valid_i),
        .addr_i(data1_addr),
        .write_en_i(data1_write_en),
        .data_i(data1_i),
        .data_o(data1_o),
        .id_o(data1_id_o),
        .valid_o(data1_valid_o)
    );

    output_buffer u_output_buffer (
        .clk(clk),
        .rst(rst),
        .data_i(output_data_i),
        .valid_i(output_valid_i),
        .result_o(output_result_o),
        .result_valid_o(output_result_valid_o)
    );

    // ---------------
    // 直接连线示例（后续补充时序逻辑）
    // ---------------
    assign weight_i         = data_i;
    assign weight_id        = 2'd1;
    assign weight_write_en  = start;
    assign weight_w_addr    = 4'd0;
    assign weight_read_req  = 1'b0;
    assign weight_r_addr    = 4'd0;

    assign data0_i          = data_i;
    assign data0_id         = 2'd1;
    assign data0_valid_i    = 1'b1;
    assign data0_addr       = 2'd0;
    assign data0_write_en   = 1'b0;

    assign data1_i          = data_i;
    assign data1_id         = 2'd2;
    assign data1_valid_i    = 1'b1;
    assign data1_addr       = 2'd0;
    assign data1_write_en   = 1'b0;

    genvar i,j;
    generate
        for (i = 0; i < 4; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin
                assign output_data_i[i][j] = 18'd0;
                assign output_valid_i[i][j] = 1'b0;
            end
        end
    endgenerate

    assign result_o = output_result_o;
    assign result_valid_o = output_result_valid_o;

endmodule