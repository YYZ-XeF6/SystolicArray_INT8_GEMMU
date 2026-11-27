// Analogous to tpu, result from systolic array is
// written into the output buffer diagonally,
// and then read out one by one in row-major order.

// If a row of valid_q is high,
// output the corresponding data one by one in row-major order,
// and then set the valid_q to low one by one.

// Every 4 cycles, a group of 4 valid_i will be set to high,
// and the corresponding data_i will update at the same time.
// The output buffer will check the valid_i,
// and update the result_o accordingly.

module output_buffer
(
    input                                   clk,
    input                                   rst,
    input                                   flush_i,

    input       [17:0]                      data_i [3:0][3:0],
    input                                   valid_i [3:0][3:0],
    input       [1:0]                       id_i [3:0][3:0],

    output  reg [17:0]                      result_o,
    output  reg                             result_valid_o,
    output  reg [1:0]                       id_o
);

    reg [17:0]  result_array [3:0][3:0];
    reg [1:0]   id_array [3:0][3:0];
    reg [3:0]   valid_q [3:0];
    reg [1:0]   row_idx;
    reg [1:0]   col_idx;
    reg         outputting;

    integer i, j;

    reg [1:0]   ready_row;
    reg         row_found;

    reg [1:0]   id_reg [3:0][3:0]; // Register to store 2-bit id_i for each row

    always_comb begin
        row_found = 1'b0;
        ready_row = 2'd0;
        for (integer k = 0; k < 4; k = k + 1) begin
            if ((valid_q[k] == 4'b1111) && !row_found) begin
                ready_row = k;
                row_found = 1'b1;
            end
        end
    end

    // ---- Sequential Logic ----
    always_ff @(posedge clk) begin
        if (rst || flush_i) begin
            for (i = 0; i < 4; i = i + 1) begin
                for (j = 0; j < 4; j = j + 1) begin
                    result_array[i][j] <= '0;
                    id_array[i][j] <= '0;
                end
                valid_q[i] <= 4'b0000;
            end
            row_idx        <= 2'd0;
            col_idx        <= 2'd0;
            outputting     <= 1'b0;
            result_o       <= '0;
            result_valid_o <= 1'b0;
        end
        else begin
            // Default: no valid output
            result_valid_o <= 1'b0;
            result_o       <= '0;

            // ---- Write Path: latch incoming data ----
            for (i = 0; i < 4; i = i + 1) begin
                for (j = 0; j < 4; j = j + 1) begin
                    if (valid_i[i][j]) begin
                        result_array[i][j] <= data_i[i][j];
                        id_array[i][j] <= id_i[i][j];
                        valid_q[i][j]   <= 1'b1;
                    end
                end
            end

            // ---- Read Path: output one element per cycle ----
            if (outputting) begin
                // Continue outputting current row
                result_o       <= result_array[row_idx][col_idx];
                id_o           <= id_array[row_idx][col_idx];
                result_valid_o <= 1'b1;
                valid_q[row_idx][col_idx] <= 1'b0;

                if (col_idx == 2'd3) begin
                    // Last column done, reset col_idx and stop outputting
                    col_idx    <= 2'd0;
                    outputting <= 1'b0;
                end else begin
                    col_idx <= col_idx + 2'd1;
                end
            end else if (row_found) begin
                // Registering row_idx and starting output from column 0
                row_idx        <= ready_row;
                col_idx        <= 2'd0; // Start from column 0
                outputting     <= 1'b1;

                // Output col 0 immediately using combinational ready_row
                result_o       <= result_array[ready_row][0];
                result_valid_o <= 1'b1;
                id_o           <= id_array[ready_row][0]; // Output id_o with the first data
                valid_q[ready_row][0] <= 1'b0;

                // Increment col_idx to prepare for next cycle
                col_idx <= 2'd1;
            end
        end
    end

endmodule
