/// @brief 4*4 weight buffer, support row-read and element-write

module weight_buffer
(
    input                                   clk,
    input                                   rst,

    input                                   read_req_i,

    // only upper 2bits of r_addr_i are used for row-read
    input           [3:0]                   r_addr_i,

    // all 4 bits of w_addr_i are used for element-write
    input           [3:0]                   w_addr_i,

    input                                   write_en_i,
    input           [7:0]                   weight_i,
    
    output  reg     [7:0]                   weight_o [3:0]
);

    reg [7:0] reg_array [3:0][3:0];

    integer i, j;

    always_ff @(posedge clk) begin
        if (rst) begin : reset
            for (i = 0; i < 4; i = i + 1) begin
                for (j = 0; j < 4; j = j + 1) begin
                    reg_array[i][j] <= '0;
                end
                weight_o[i] <= '0;
            end
        end
        else if (write_en_i) begin : write
            // w_addr_i[3:2] selects row
            // w_addr_i[1:0] selects column
            reg_array[w_addr_i[3:2]][w_addr_i[1:0]] <= weight_i;
            for (i = 0; i < 4; i = i + 1) begin
                weight_o[i] <= '0;
            end
        end
        // writting priority is higher than reading
        else if (read_req_i) begin : read
            // r_addr_i[3:2] selects row
            // r_addr_i[1:0] is ignored in row-read mode
            for (i = 0; i < 4; i = i + 1) begin
                weight_o[i] <= reg_array[r_addr_i[3:2]][i];
            end
        end
        else begin : hold
            for (i = 0; i < 4; i = i + 1) begin
                weight_o[i] <= weight_o[i];
            end
        end
    end
    
endmodule