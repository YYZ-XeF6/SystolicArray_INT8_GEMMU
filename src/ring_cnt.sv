`include "defines.sv"

module ring_cnt #(
    parameter size = `ROW_NUM
) (
    input               clk,
    input               rst,
    input               enable,
    input               set_en,
    input   [size-1:0]  set,
    output  [size-1:0]  cnt
);
    genvar i;

    reg [size-1:0] cnt_reg;

    always_ff @(posedge clk) begin : ring_counter
        if (rst) begin
            cnt_reg <= 0;
        end else if (set_en) begin
            cnt_reg <= set;
        end else if (enable) begin
            cnt_reg <= {cnt_reg[size-2:0], cnt_reg[size-1]};
        end else begin
            cnt_reg <= cnt_reg;
        end
    end
    
    assign cnt = cnt_reg;
    
endmodule