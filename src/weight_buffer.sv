/// @brief 4*4 weight buffer, support row-read and element-write

module weight_buffer
(
    input                                   clk,
    input                                   rst,

    // current task id
    input           [1:0]                   id_i,

    // Pulse read_req_i high for one cycle to trigger one row read.
    // The "update every 4 cycles" cadence is handled by the external controller;
    // this buffer does not implement any internal 4-cycle counter.
    input                                   read_req_i,

    // only upper 2bits of r_addr_i are used for row-read
    input           [3:0]                   r_addr_i,

    // all 4 bits of w_addr_i are used for element-write
    input           [3:0]                   w_addr_i,

    input                                   write_en_i,
    input           [7:0]                   weight_i,
    
    output  logic   [7:0]                   weight_o [3:0],
    output  logic   [1:0]                   id_o,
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
            id_o <= '0;
            valid_o <= 1'b0;
        end
        else if (write_en_i) begin : write
            // w_addr_i[3:2] selects row
            // w_addr_i[1:0] selects column
            reg_array[w_addr_i[3:2]][w_addr_i[1:0]] <= weight_i;
            for (i = 0; i < 4; i = i + 1) begin
                weight_o[i] <= '0;
            end
            valid_o <= 1'b0;
        end
        // writing priority is higher than reading
        else if (read_req_i) begin : read
            // r_addr_i[3:2] selects row
            // r_addr_i[1:0] is ignored in row-read mode
            for (i = 0; i < 4; i = i + 1) begin
                weight_o[i] <= reg_array[r_addr_i[3:2]][i];
            end
            id_o <= id_i;
            valid_o <= 1'b1;
        end
        else begin : hold
            for (i = 0; i < 4; i = i + 1) begin
                weight_o[i] <= weight_o[i];
            end
            id_o <= id_o;
            valid_o <= 1'b0;
        end
    end
    
endmodule