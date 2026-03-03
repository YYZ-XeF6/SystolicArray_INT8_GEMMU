module output_buffer (
    input                               clk,
    input                               rst,

    // 4-cycle loop wen_i and sel_i
    input                               wen_i,
    input       [`SIZE-1:0]             sel_i,
    input       [`OUTPUT_WIDTH-1:0]     result_i    [`ROW_SIZE-1:0],
    output      [`OUTPUT_WIDTH-1:0]     result_o    [`ROW_SIZE-1:0],

    input       [`ID_WIDTH-1:0]         id_i,
    input                               id_wen_i,
    output  reg [`ID_WIDTH-1:0]         id_o
);

reg [`ID_WIDTH-1:0] id;

reg [`OUTPUT_WIDTH-1:0] reg_array [`ROW_SIZE-1:0][`COLUMN_SIZE-1:0];

always_ff @( posedge clk ) begin
    if(rst) begin
        id <= `ID_WIDTH'b0;
    end
    else if(id_wen_i)begin
        id <= id_i;
    end
    else begin
        id <= id;
    end
end

assign id_o = id;
    
wire [`SIZE-1:0] write_sel [`ROW_SIZE-1:0];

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

always @(posedge clk) begin
    if(rst) begin : reset
        for (integer i = 0; i < `ROW_SIZE; i = i + 1) begin
            for (integer j = 0; j < `COLUMN_SIZE; j = j + 1) begin
                reg_array[i][j] <= `OUTPUT_WIDTH'b0;
            end            
        end
    end
    else if (wen_i) begin : write
        for (integer i = 0; i < `ROW_SIZE; i = i + 1) begin
            for (integer j = 0; j < `COLUMN_SIZE; j = j + 1) begin
                if (write_sel[i][j]) begin
                    reg_array[i][j] <= result_i[i];
                end
                else begin
                    reg_array[i][j] <= reg_array[i][j];
                end
            end            
        end
    end
    else begin
        for (integer i = 0; i < `ROW_SIZE; i = i + 1) begin
            for (integer j = 0; j < `COLUMN_SIZE; j = j + 1) begin
                reg_array[i][j] <= reg_array[i][j];
            end            
        end
    end
end

always_ff @(posedge clk) begin : read
    for (integer i = 0; i < `ROW_SIZE; i = i + 1) begin
        result_o[i] <= reg_array[i][0];
    end
end

endmodule