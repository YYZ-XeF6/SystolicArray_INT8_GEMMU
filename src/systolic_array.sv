`include "src/pe.sv"
module systolic_array (
    input [31:0] data_i,
    input [31:0] weight_i,
    input clk,
    input rst,
    input flush_i,
    input data_valid,
    input weight_valid,
    input [1:0] id,

    output [17:0] sa_result_o [3:0][3:0],
    output sa_result_enable [3:0][3:0],
    output [1:0] id_o_array [3:0][3:0]
);

    reg [8:0] di10, di20, di21, di30, di31, di32;   //reg[8]---valid
    reg [8:0] wi01, wi02, wi12, wi03, wi13, wi23;

    pe pe00 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(data_valid),
        .a_i(data_i[7:0]),
        .b_i(weight_i[7:0]),
        .id_i(id),             //id for a_i and b_i, used for matching the result_o
        .prop_valid(prop_valid00),
        .a_o(a_o00),
        .b_o(b_o00),
        .result_o(sa_result_o[0][0]),
        .result_enable(sa_result_enable[0][0]),
        .id_o(id_o00)
    );
    wire prop_valid00;
    wire [7:0] a_o00, b_o00;
    wire [1:0] id_o00;

    always_ff @(posedge clk) begin
        if(rst) begin
            wi01 <= 9'b0;
        end
        else begin
            wi01 <= data_valid? {weight_valid, weight_i[15:8]} : wi01;
        end
    end
    assign b_i01 = prop_valid00? wi01[7:0] : 8'b0;
    wire [7:0] b_i01;
    pe pe01 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(prop_valid00),
        .a_i(a_o00),
        .b_i(b_i01),
        .id_i(id_o00),
        .prop_valid(prop_valid01),
        .a_o(a_o01),
        .b_o(b_o01),
        .result_o(sa_result_o[0][1]),
        .result_enable(sa_result_enable[0][1]),
        .id_o(id_o01)
    );
    wire prop_valid01;
    wire [7:0] a_o01, b_o01;
    wire [1:0] id_o01;

    always_ff @( posedge clk ) begin
        if(rst) begin
            wi02 <= 9'b0;
            wi12 <= 9'b0;
        end
        else begin
            wi12 <= data_valid? {weight_valid, weight_i[23:16]} : wi12;
            wi02 <= prop_valid00? wi12 : wi02;
        end
    end
    assign b_i02 = prop_valid01? wi02[7:0] : 8'b0;
    wire [7:0] b_i02;
    pe pe02 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(prop_valid01),
        .a_i(a_o01),
        .b_i(b_i02),
        .id_i(id_o01),
        .prop_valid(prop_valid02),
        .a_o(a_o02),
        .b_o(b_o02),
        .result_o(sa_result_o[0][2]),
        .result_enable(sa_result_enable[0][2]),
        .id_o(id_o02)
    );
    wire prop_valid02;
    wire [7:0] a_o02, b_o02;
    wire [1:0] id_o02;

    always_ff @( posedge clk ) begin
        if(rst) begin
            wi03 <= 9'b0;
            wi13 <= 9'b0;
            wi23 <= 9'b0;
        end
        else begin
            wi23 <= data_valid? {weight_valid, weight_i[31:24]} : wi23;
            wi13 <= prop_valid00? wi23 : wi13;
            wi03 <= prop_valid01? wi13 : wi03;
        end
    end
    assign b_i03 = prop_valid02? wi03[7:0] : 8'b0;
    wire [7:0] b_i03;
    pe pe03 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(prop_valid02),
        .a_i(a_o02),
        .b_i(b_i03),
        .id_i(id_o02),
        .prop_valid(prop_valid03),
        .a_o(a_o03),
        .b_o(b_o03),
        .result_o(sa_result_o[0][3]),
        .result_enable(sa_result_enable[0][3]),
        .id_o(id_o03)
    );
    wire prop_valid03;
    wire [7:0] a_o03, b_o03;
    wire [1:0] id_o03;
    
    always_ff @( posedge clk ) begin
        if(rst) begin
            di10 <= 9'b0;
            id_i10_di10 <= 2'b00;
        end
        else begin
            di10 <= weight_valid? {data_valid, data_i[15:8]} : di10;
            id_i10_di10 <= data_valid? id : id_i10_di10;
        end
    end
    assign a_i10 = prop_valid00? di10 : 9'b0;
    assign id_i10 = prop_valid00? id_i10_di10 : 2'b00;
    wire [8:0] a_i10; reg [1:0] id_i10_di10; wire [1:0] id_i10;
    pe pe10 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(a_i10[8]),
        .a_i(a_i10[7:0]),
        .b_i(b_o00),
        .id_i(id_i10),
        .prop_valid(prop_valid10),
        .a_o(a_o10),
        .b_o(b_o10),
        .result_o(sa_result_o[1][0]),
        .result_enable(sa_result_enable[1][0]),
        .id_o(id_o10)
    );
    wire prop_valid10;
    wire [7:0] a_o10, b_o10;
    wire [1:0] id_o10;

    pe pe11 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(prop_valid10),
        .a_i(a_o10),
        .b_i(b_o01),
        .id_i(id_o10),
        .prop_valid(prop_valid11),
        .a_o(a_o11),
        .b_o(b_o11),
        .result_o(sa_result_o[1][1]),
        .result_enable(sa_result_enable[1][1]),
        .id_o(id_o11)
    );
    wire prop_valid11;
    wire [7:0] a_o11, b_o11;
    wire [1:0] id_o11;

    pe pe12 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(prop_valid11),
        .a_i(a_o11),
        .b_i(b_o02),
        .id_i(id_o11),
        .prop_valid(prop_valid12),
        .a_o(a_o12),
        .b_o(b_o12),
        .result_o(sa_result_o[1][2]),
        .result_enable(sa_result_enable[1][2]),
        .id_o(id_o12)
    );
    wire prop_valid12;
    wire [7:0] a_o12, b_o12;
    wire [1:0] id_o12;

    pe pe13 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(prop_valid12),
        .a_i(a_o12),
        .b_i(b_o03),
        .id_i(id_o12),
        .prop_valid(prop_valid13),
        .a_o(a_o13),
        .b_o(b_o13),
        .result_o(sa_result_o[1][3]),
        .result_enable(sa_result_enable[1][3]),
        .id_o(id_o13)
    );
    wire prop_valid13;
    wire [7:0] a_o13, b_o13;
    wire [1:0] id_o13;

    always_ff @( posedge clk ) begin
        if(rst) begin
            di20 <= 9'b0;
            di21 <= 9'b0;
            id_i20_di21 <= 2'b00;
            id_i20_di20 <= 2'b00;
        end
        else begin
            di21 <= weight_valid? {data_valid, data_i[23:16]} : di21;
            di20 <= prop_valid00? di21 : di20;
            id_i20_di21 <= data_valid? id : id_i20_di21;
            id_i20_di20 <= prop_valid00? id_i20_di21 : id_i20_di20;
        end
    end
    assign a_i20 = prop_valid10? di20 : 9'b0;
    assign id_i20 = prop_valid10? id_i20_di20 : 2'b00;
    wire [8:0] a_i20; reg [1:0] id_i20_di21, id_i20_di20; wire [1:0] id_i20;
    pe pe20 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(a_i20[8]),
        .a_i(a_i20[7:0]),
        .b_i(b_o10),
        .id_i(id_i20),
        .prop_valid(prop_valid20),
        .a_o(a_o20),
        .b_o(b_o20),
        .result_o(sa_result_o[2][0]),
        .result_enable(sa_result_enable[2][0]),
        .id_o(id_o20)
    );
    wire prop_valid20;
    wire [7:0] a_o20, b_o20;
    wire [1:0] id_o20;

    pe pe21 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(prop_valid20),
        .a_i(a_o20),
        .b_i(b_o11),
        .id_i(id_o20),
        .prop_valid(prop_valid21),
        .a_o(a_o21),
        .b_o(b_o21),
        .result_o(sa_result_o[2][1]),
        .result_enable(sa_result_enable[2][1]),
        .id_o(id_o21)
    );
    wire prop_valid21;
    wire [7:0] a_o21, b_o21;
    wire [1:0] id_o21;

    pe pe22 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(prop_valid21),
        .a_i(a_o21),
        .b_i(b_o12),
        .id_i(id_o21),
        .prop_valid(prop_valid22),
        .a_o(a_o22),
        .b_o(b_o22),
        .result_o(sa_result_o[2][2]),
        .result_enable(sa_result_enable[2][2]),
        .id_o(id_o22)
    );
    wire prop_valid22;
    wire [7:0] a_o22, b_o22;
    wire [1:0] id_o22;

    pe pe23 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(prop_valid22),
        .a_i(a_o22),
        .b_i(b_o13),
        .id_i(id_o22),
        .prop_valid(prop_valid23),
        .a_o(a_o23),
        .b_o(b_o23),
        .result_o(sa_result_o[2][3]),
        .result_enable(sa_result_enable[2][3]),
        .id_o(id_o23)
    );
    wire prop_valid23;
    wire [7:0] a_o23, b_o23;
    wire [1:0] id_o23;

    always_ff @( posedge clk ) begin
        if(rst) begin
            di30 <= 9'b0;
            di31 <= 9'b0;
            di32 <= 9'b0;
            id_i30_di32 <= 2'b00;
            id_i30_di31 <= 2'b00;
            id_i30_di30 <= 2'b00;
        end
        else begin
            di32 <= weight_valid? {data_valid, data_i[31:24]} : di32;
            di31 <= prop_valid00? di32 : di31;
            di30 <= prop_valid10? di31 : di30;
            id_i30_di32 <= data_valid? id : id_i30_di32;
            id_i30_di31 <= prop_valid00? id_i30_di32 : id_i30_di31;
            id_i30_di30 <= prop_valid10? id_i30_di31 : id_i30_di30;
        end
    end
    assign a_i30 = prop_valid20? di30 : 9'b0;
    assign id_i30 = prop_valid20? id_i30_di30 : 2'b00;
    wire [8:0] a_i30; reg [1:0] id_i30_di32, id_i30_di31, id_i30_di30; wire [1:0] id_i30;
    pe pe30 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(a_i30[8]),
        .a_i(a_i30[7:0]),
        .b_i(b_o20),
        .id_i(id_i30),
        .prop_valid(prop_valid30),
        .a_o(a_o30),
        .b_o(b_o30),
        .result_o(sa_result_o[3][0]),
        .result_enable(sa_result_enable[3][0]),
        .id_o(id_o30)
    );
    wire prop_valid30;
    wire [7:0] a_o30, b_o30;
    wire [1:0] id_o30;

    pe pe31 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(prop_valid30),
        .a_i(a_o30),
        .b_i(b_o21),
        .id_i(id_o30),
        .prop_valid(prop_valid31),
        .a_o(a_o31),
        .b_o(b_o31),
        .result_o(sa_result_o[3][1]),
        .result_enable(sa_result_enable[3][1]),
        .id_o(id_o31)
    );
    wire prop_valid31;
    wire [7:0] a_o31, b_o31;
    wire [1:0] id_o31;

    pe pe32 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(prop_valid31),
        .a_i(a_o31),
        .b_i(b_o22),
        .id_i(id_o31),
        .prop_valid(prop_valid32),
        .a_o(a_o32),
        .b_o(b_o32),
        .result_o(sa_result_o[3][2]),
        .result_enable(sa_result_enable[3][2]),
        .id_o(id_o32)
    );
    wire prop_valid32;
    wire [7:0] a_o32, b_o32;
    wire [1:0] id_o32;

    pe pe33 (
        .clk(clk),
        .rst(rst),
        .flush(flush_i),
        .valid_i(prop_valid32),
        .a_i(a_o32),
        .b_i(b_o23),
        .id_i(id_o32),
        .prop_valid(prop_valid33),
        .a_o(a_o33),
        .b_o(b_o33),
        .result_o(sa_result_o[3][3]),
        .result_enable(sa_result_enable[3][3]),
        .id_o(id_o33)
    );
    wire prop_valid33;
    wire [7:0] a_o33, b_o33;
    wire [1:0] id_o33;

    assign id_o_array[0][0] = sa_result_enable[0][0] ? id_o00 : 2'b00;
    assign id_o_array[0][1] = sa_result_enable[0][1] ? id_o01 : 2'b00;
    assign id_o_array[0][2] = sa_result_enable[0][2] ? id_o02 : 2'b00;
    assign id_o_array[0][3] = sa_result_enable[0][3] ? id_o03 : 2'b00;
    assign id_o_array[1][0] = sa_result_enable[1][0] ? id_o10 : 2'b00;
    assign id_o_array[1][1] = sa_result_enable[1][1] ? id_o11 : 2'b00;
    assign id_o_array[1][2] = sa_result_enable[1][2] ? id_o12 : 2'b00;
    assign id_o_array[1][3] = sa_result_enable[1][3] ? id_o13 : 2'b00;
    assign id_o_array[2][0] = sa_result_enable[2][0] ? id_o20 : 2'b00;
    assign id_o_array[2][1] = sa_result_enable[2][1] ? id_o21 : 2'b00;
    assign id_o_array[2][2] = sa_result_enable[2][2] ? id_o22 : 2'b00;
    assign id_o_array[2][3] = sa_result_enable[2][3] ? id_o23 : 2'b00;
    assign id_o_array[3][0] = sa_result_enable[3][0] ? id_o30 : 2'b00;
    assign id_o_array[3][1] = sa_result_enable[3][1] ? id_o31 : 2'b00;
    assign id_o_array[3][2] = sa_result_enable[3][2] ? id_o32 : 2'b00;
    assign id_o_array[3][3] = sa_result_enable[3][3] ? id_o33 : 2'b00;

endmodule
