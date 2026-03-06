module systolic_array (
    input [31:0] data_i,
    input [31:0] weight_i,
    input clk,
    input rst,
    input data_valid,
    input weight_valid,
    input [1:0] id,

    output [17:0] sa_result_o [3:0][3:0],
    output reg sa_result_enable [3:0][3:0]
);
    //id?
    reg [8:0] di10, di20, di21, di30, di31, di32;   //reg[8] valid
    reg [8:0] wi01, wi02, wi12, wi03, wi13, wi23;

    pe pe00 (
        .clk(clk),
        .rst(rst),
        .valid_i(data_valid),   //?? data and weight, &?
        .a_i(data_i[7:0]),
        .b_i(weight_i[7:0]),
        .prop_valid(prop_valid00),
        .a_o(a_o00),
        .b_o(b_o00),
        .result_o(sa_result_o[0][0]),
        .result_enable(sa_result_enable[0][0])
    );
    wire prop_valid00;
    wire [7:0] a_o00, b_o00;

    always_ff @(posedge clk) begin
        if(rst) begin
            wi01 <= 9'b0;
        end
        else begin
            wi01 <= {weight_valid, weight_i[15:8]};
        end
    end
    pe pe01 (
        .clk(clk),
        .rst(rst),
        .valid_i(wi01[8]),
        .a_i(a_o00),
        .b_i(wi01[7:0]),
        .prop_valid01(prop_valid01),
        .a_o(a_o01),
        .b_o(b_o01),
        .result_o(sa_result_o[0][1]),
        .result_enable(sa_result_enable[0][1])
    );
    wire prop_valid01;
    wire [7:0] a_o01, b_o01;

    always_ff @( posedge clk ) begin
        if(rst) begin
            wi02 <= 9'b0;
            wi12 <= 9'b0;
        end
        else begin
            wi12 <= {weight_valid, weight_i[23:16]};
            wi02 <= wi12;
        end
    end
    pe pe02 (
        .clk(clk),
        .rst(rst),
        .valid_i(wi02[8]),
        .a_i(a_o01),
        .b_i(wi02[7:0]),
        .prop_valid02(prop_valid02),
        .a_o(a_o02),
        .b_o(b_o02),
        .result_o(sa_result_o[0][2]),
        .result_enable(sa_result_enable[0][2])
    );
    wire prop_valid02;
    wire [7:0] a_o02, b_o02;

    always_ff @( posedge clk ) begin
        if(rst) begin
            wi03 <= 9'b0;
            wi13 <= 9'b0;
            wi23 <= 9'b0;
        end
        else begin
            wi23 <= {weight_valid, weight_i[31:24]};
            wi13 <= wi23;
            wi03 <= wi13;
        end
    end
    pe pe03 (
        .clk(clk),
        .rst(rst),
        .valid_i(wi03[8]),
        .a_i(a_o02),
        .b_i(wi03[7:0]),
        .prop_valid03(prop_valid03),
        .a_o(a_o03),
        .b_o(b_o03),
        .result_o(sa_result_o[0][3]),
        .result_enable(sa_result_enable[0][3])
    );
    wire prop_valid03;
    wire [7:0] a_o03, b_o03;
    
    always_ff @( posedge clk ) begin
        if(rst) begin
            di10 <= 9'b0;
        end
        else begin
            di10 <= {data_valid, data_i[15:8]};
        end
    end
    pe pe10 (
        .clk(clk),
        .rst(rst),
        .valid_i(di10[8]),
        .a_i(di10[7:0]),
        .b_i(b_o00),
        .prop_valid10(prop_valid10),
        .a_o(a_o10),
        .b_o(b_o10),
        .result_o(sa_result_o[1][0]),
        .result_enable(sa_result_enable[1][0])
    );
    wire prop_valid10;
    wire [7:0] a_o10, b_o10;

    pe pe11 (
        .clk(clk),
        .rst(rst),
        .valid_i(prop_valid10),
        .a_i(a_o10),
        .b_i(b_o01),
        .prop_valid11(prop_valid11),
        .a_o(a_o11),
        .b_o(b_o11),
        .result_o(sa_result_o[1][1]),
        .result_enable(sa_result_enable[1][1])
    );
    wire prop_valid11;
    wire [7:0] a_o11, b_o11;

    pe pe12 (
        .clk(clk),
        .rst(rst),
        .valid_i(prop_valid11),
        .a_i(a_o11),
        .b_i(b_o02),
        .prop_valid12(prop_valid12),
        .a_o(a_o12),
        .b_o(b_o12),
        .result_o(sa_result_o[1][2]),
        .result_enable(sa_result_enable[1][2])
    );
    wire prop_valid12;
    wire [7:0] a_o12, b_o12;

    pe pe13 (
        .clk(clk),
        .rst(rst),
        .valid_i(prop_valid12),
        .a_i(a_o12),
        .b_i(b_o03),
        .prop_valid13(prop_valid13),
        .a_o(a_o13),
        .b_o(b_o13),
        .result_o(sa_result_o[1][3]),
        .result_enable(sa_result_enable[1][3])
    );
    wire prop_valid13;
    wire [7:0] a_o13, b_o13;

    always_ff @( posedge clk ) begin
        if(rst) begin
            di20 <= 9'b0;
            di21 <= 9'b0;
        end
        else begin
            di21 <= {data_valid, data_i[23:16]};
            di20 <= di21;
        end
    end
    pe pe20 (
        .clk(clk),
        .rst(rst),
        .valid_i(di20[8]),
        .a_i(di20[7:0]),
        .b_i(b_o10),
        .prop_valid20(prop_valid20),
        .a_o(a_o20),
        .b_o(b_o20),
        .result_o(sa_result_o[2][0]),
        .result_enable(sa_result_enable[2][0])
    );
    wire prop_valid20;
    wire [7:0] a_o20, b_o20;

    pe pe21 (
        .clk(clk),
        .rst(rst),
        .valid_i(prop_valid20),
        .a_i(a_o20),
        .b_i(b_o11),
        .prop_valid21(prop_valid21),
        .a_o(a_o21),
        .b_o(b_o21),
        .result_o(sa_result_o[2][1]),
        .result_enable(sa_result_enable[2][1])
    );
    wire prop_valid21;
    wire [7:0] a_o21, b_o21;

    pe pe22 (
        .clk(clk),
        .rst(rst),
        .valid_i(prop_valid21),
        .a_i(a_o21),
        .b_i(b_o12),
        .prop_valid22(prop_valid22),
        .a_o(a_o22),
        .b_o(b_o22),
        .result_o(sa_result_o[2][2]),
        .result_enable(sa_result_enable[2][2])
    );
    wire prop_valid22;
    wire [7:0] a_o22, b_o22;

    pe pe23 (
        .clk(clk),
        .rst(rst),
        .valid_i(prop_valid22),
        .a_i(a_o22),
        .b_i(b_o13),
        .prop_valid23(prop_valid23),
        .a_o(a_o23),
        .b_o(b_o23),
        .result_o(sa_result_o[2][3]),
        .result_enable(sa_result_enable[2][3])
    );
    wire prop_valid23;
    wire [7:0] a_o23, b_o23;

    always_ff @( posedge clk ) begin
        if(rst) begin
            di30 <= 9'b0;
            di31 <= 9'b0;
            di32 <= 9'b0;
        end
        else begin
            di32 <= {data_valid, data_i[31:24]};
            di31 <= di32;
            di30 <= di31;
        end
    end
    pe pe30 (
        .clk(clk),
        .rst(rst),
        .valid_i(di30[8]),
        .a_i(di30[7:0]),
        .b_i(b_o20),
        .prop_valid30(prop_valid30),
        .a_o(a_o30),
        .b_o(b_o30),
        .result_o(sa_result_o[3][0]),
        .result_enable(sa_result_enable[3][0])
    );
    wire prop_valid30;
    wire [7:0] a_o30, b_o30;

    pe pe31 (
        .clk(clk),
        .rst(rst),
        .valid_i(prop_valid30),
        .a_i(a_o30),
        .b_i(b_o21),
        .prop_valid31(prop_valid31),
        .a_o(a_o31),
        .b_o(b_o31),
        .result_o(sa_result_o[3][1]),
        .result_enable(sa_result_enable[3][1])
    );
    wire prop_valid31;
    wire [7:0] a_o31, b_o31;

    pe pe32 (
        .clk(clk),
        .rst(rst),
        .valid_i(prop_valid31),
        .a_i(a_o31),
        .b_i(b_o22),
        .prop_valid32(prop_valid32),
        .a_o(a_o32),
        .b_o(b_o32),
        .result_o(sa_result_o[3][2]),
        .result_enable(sa_result_enable[3][2])
    );
    wire prop_valid32;
    wire [7:0] a_o32, b_o32;

    pe pe33 (
        .clk(clk),
        .rst(rst),
        .valid_i(prop_valid32),
        .a_i(a_o32),
        .b_i(b_o23),
        .prop_valid33(prop_valid33),
        .a_o(a_o33),
        .b_o(b_o33),
        .result_o(sa_result_o[3][3]),
        .result_enable(sa_result_enable[3][3])
    );
    wire prop_valid33;
    wire [7:0] a_o33, b_o33;
    
endmodule