/// @brief 4*4 weight buffer, support row-read (combinational) and element-write (sequential)


module weight_buffer
(
    input                                   clk,
    input                                   rst,

    input           [1:0]                   r_addr_i,

    // all 4 bits of w_addr_i are used for element-write
    input           [3:0]                   w_addr_i,

    input                                   write_en_i,
    input           [7:0]                   weight_i,
    
    output  logic   [7:0]                   weight_o [3:0],
    output  logic                           valid_o
);

    logic [7:0] reg_array [3:0][3:0];

    integer i, j;

    always_ff @(posedge clk) begin
        if (rst) begin : reset
            for (i = 0; i < 4; i = i + 1) begin
                for (j = 0; j < 4; j = j + 1) begin
                    reg_array[i][j] <= '0;
                end
                weight_o[i] <= '0;
            end
            valid_o <= 1'b0;
        end
        else if (write_en_i) begin : write
            // w_addr_i[3:2] selects row
            // w_addr_i[1:0] selects column
            reg_array[w_addr_i[3:2]][w_addr_i[1:0]] <= weight_i;
            for (i = 0; i < 4; i = i + 1) begin
                weight_o[i] <= '0;
            end
            // set weight_buffer valid
            if(w_addr_i == 4'b1111)begin
                valid_o <= 1'b1;
            end
            else begin
                valid_o <= 1'b0;
            end
        
        end
        else begin : hold
            for (i = 0; i < 4; i = i + 1) begin
                weight_o[i] <= weight_o[i];
            end
        end
    end

    always_comb begin
        for (i = 0; i < 4; i = i + 1) begin
            weight_o[i] = reg_array[r_addr_i][i];
        end
    end
    
endmodule
