// Analogous to tpu, result from systolic array is
// written into the output buffer diagonally,
// and then read out one by one in row-major order.

`include "defines.sv"

module output_buffer (
    input                                   clk,
    input                                   rst,

    // 4-cycle loop wen_i and sel_i
    input                                   wen_i,
    input           [`SIZE-1:0]             sel_i,
    
    input           [`OUTPUT_WIDTH-1:0]     result_i [`ROW_SIZE-1:0],
    output  reg     [`OUTPUT_WIDTH-1:0]     result_o,

    input           [`ID_WIDTH-1:0]         id_i,
    input                                   id_wen_i,
    output  reg     [`ID_WIDTH-1:0]         id_o
);

reg [`OUTPUT_WIDTH-1:0] reg_array [`ROW_SIZE-1:0][`COLUMN_SIZE-1:0];

always_ff @( posedge clk ) begin
    if(rst) begin
        id_o <= `ID_WIDTH'b0;
    end
    else if(id_wen_i)begin
        id_o <= id_i;
    end
    else begin
        id_o <= id_o;
    end
end
    
wire [`SIZE-1:0] write_sel [`ROW_SIZE-1:0];
wire [`SIZE-1:0] read_sel = {sel_i[`SIZE-1], sel_i[`SIZE-2:0]};

genvar s;
generate
    for (s = 0; s < `ROW_SIZE; s = s + 1) begin : select
        if (s == 0) begin
            assign write_sel[s] = sel_i;
        end
        else begin
            // Circular right shift sel_i by s positions
            // For a 4-bit signal, s=1: {sel_i[0], sel_i[3:1]}
            assign write_sel[s] = {sel_i[s-1:0], sel_i[`SIZE-1:s]};
        end
    end
endgenerate

reg [`SIZE-1:0] idx;

ring_cnt output_idx #(
    .size(`SIZE)
) (
    .clk(clk),
    .rst(rst),
    .enable(1'b1),
    .set_en(wen_i),
    .set(`SIZE'b1),
    .cnt(idx)
);

integer i, j;

always @(posedge clk) begin
    if(rst) begin : reset
        for (i = 0; i < `ROW_SIZE; i = i + 1) begin
            for (j = 0; j < `COLUMN_SIZE; j = j + 1) begin
                reg_array[i][j] <= `OUTPUT_WIDTH'b0;
            end            
        end
        result_o <= `OUTPUT_WIDTH'b0;
    end
    else if (wen_i) begin : write
        for (i = 0; i < `ROW_SIZE; i = i + 1) begin
            for (j = 0; j < `COLUMN_SIZE; j = j + 1) begin
                if (write_sel[i][j]) begin
                    reg_array[i][j] <= result_i[i];
                end
                else begin
                    reg_array[i][j] <= reg_array[i][j];
                end
            end
            case (idx)
                `SIZE'b0001: result_o <= reg_array[i][0];
                `SIZE'b0010: result_o <= reg_array[i][1];
                `SIZE'b0100: result_o <= reg_array[i][2];
                `SIZE'b1000: result_o <= reg_array[i][3];
                default: result_o <= `OUTPUT_WIDTH'b0;
            endcase
        end
    end
    else begin
        for (i = 0; i < `ROW_SIZE; i = i + 1) begin
            for (j = 0; j < `COLUMN_SIZE; j = j + 1) begin
                reg_array[i][j] <= reg_array[i][j];
            end
            case (idx)
                `SIZE'b0001: result_o <= reg_array[i][0];
                `SIZE'b0010: result_o <= reg_array[i][1];
                `SIZE'b0100: result_o <= reg_array[i][2];
                `SIZE'b1000: result_o <= reg_array[i][3];
                default: result_o <= `OUTPUT_WIDTH'b0;
            endcase
        end
    end
end

endmodule