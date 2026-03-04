`include "defines.sv"

module counter #(
    parameter   size_binary     =   2,
    parameter   size_one_hot    =   4
) (
    input                                   clk,
    input                                   rst,
    input                                   enable,
    input                                   set_en,
    input           [size_binary-1:0]       set,
    output          [size_binary-1:0]       cnt_binary,
    output          [size_one_hot-1:0]      cnt_one_hot
);
    reg [size_binary-1:0] cnt_reg;

    always_ff @(posedge clk) begin : counter
        if (rst) begin
            cnt_reg <= '0;
        end else if (set_en) begin
            cnt_reg <= set;
        end else if (enable) begin
            cnt_reg <= cnt_reg + 1'b1;
        end else begin
            cnt_reg <= cnt_reg;
        end
    end
    
    assign cnt_binary = cnt_reg;
    assign cnt_one_hot = size_one_hot'b1 << cnt_reg;

endmodule