`include "defines.sv"

module pe (
    input                                       clk,
    input                                       rst,

    // every 4 cycles valid
    input                                       valid_i,

    // every 4 cycles data and weight update
    input       [`DATA_WIDTH-1:0]               a_i,
    input       [`DATA_WIDTH-1:0]               b_i,

    output      [`DATA_WIDTH-1:0]               a_o,
    output      [`DATA_WIDTH-1:0]               b_o,
    output      [`OUTPUT_WIDTH-1:0]             result_o
);
    
    reg [`DATA_WIDTH-1:0] a_reg;
    reg [`DATA_WIDTH-1:0] b_reg;
    reg [`OUTPUT_WIDTH-1:0] partial_sum;
    reg mac_busy;
    reg [1:0] mac_cycle;
    reg [`OUTPUT_WIDTH-1:0] mul_mcand;
    reg [`DATA_WIDTH-1:0] mul_mplier;
    reg [`OUTPUT_WIDTH-1:0] mul_acc;
    reg [`OUTPUT_WIDTH-1:0] add_term;
    wire [`OUTPUT_WIDTH-1:0] mul_acc_step;
    
    always_ff @(posedge clk) begin
        if (rst) begin
            a_reg <= `DATA_WIDTH'b0;
            b_reg <= `DATA_WIDTH'b0;
        end
        else if (valid_i) begin
            a_reg <= a_i;
            b_reg <= b_i;
        end
        else begin
            a_reg <= a_reg;
            b_reg <= b_reg;
        end
    end

    // TODO: 4-cycle MAC

    assign a_o = a_reg;
    assign b_o = b_reg;
    assign result_o = valid_i ? `OUTPUT_WIDTH'b0 : partial_sum;

endmodule
