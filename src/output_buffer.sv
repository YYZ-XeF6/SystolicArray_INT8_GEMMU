// Analogous to tpu, result from systolic array is
// written into the output buffer diagonally,
// and then read out one by one in row-major order.

// do not use macro

// If a row of valid_q is high,
// output the corresponding data one by one in row-major order,
// and then set the valid_q to low one by one.

// Every 4 cycles, a group of 4 valid_i will be set to high,
// and the corresponding data_i will update at the same time.
// The output buffer will check the valid_i,
// and update the result_o accordingly.

// ---- Fix Summary ----
// 1. valid_q: unpacked -> packed inner dimension, to support &, case matching
// 2. Removed illegal `break` inside case (not C switch-case)
// 3. Extracted output logic from for-loop to avoid multi-row overwrite
// 4. Added priority encoder (always_comb) for row-ready detection
// 5. Used col_idx + outputting flag as state machine for sequential readout
// 6. Added result_valid_o to indicate valid output to downstream
// 7. Resolved row_idx non-blocking assignment read-in-same-cycle hazard

module output_buffer
(
    input                                   clk,
    input                                   rst,

    input       [17:0]                      data_i [3:0][3:0],
    input                                   valid_i [3:0][3:0],

    output  reg [17:0]                      result_o,
    output  reg                             result_valid_o
);

    reg [17:0]  reg_array [3:0][3:0];
    reg [3:0]   valid_q [3:0];          // [Fix #1] packed inner dimension
    reg [1:0]   row_idx;
    reg [1:0]   col_idx;
    reg         outputting;             // [Fix #5] state flag for sequential readout

    integer i, j;

    // [Fix #3/#4] Combinational priority encoder:
    // Find the first (lowest-index) row where all 4 valid bits are set.
    reg [1:0]   ready_row;
    reg         row_found;

    always_comb begin
        row_found = 1'b0;
        ready_row = 2'd0;
        for (integer k = 0; k < 4; k = k + 1) begin
            if ((valid_q[k] == 4'b1111) && !row_found) begin
                ready_row = k[1:0];
                row_found = 1'b1;
            end
        end
    end

    // ---- Sequential Logic ----
    always_ff @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 4; i = i + 1) begin
                for (j = 0; j < 4; j = j + 1) begin
                    reg_array[i][j] <= '0;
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
                        reg_array[i][j] <= data_i[i][j];
                        valid_q[i][j]   <= 1'b1;
                    end
                end
            end

            // ---- Read Path: output one element per cycle ----
            // [Fix #3] Output logic is OUTSIDE the for-loop,
            //          preventing multi-row overwrite.
            // [Fix #7] row_idx is only read after being registered,
            //          avoiding same-cycle non-blocking hazard.
            if (outputting) begin
                // Continue outputting current row
                result_o       <= reg_array[row_idx][col_idx];
                result_valid_o <= 1'b1;
                valid_q[row_idx][col_idx] <= 1'b0;

                if (col_idx == 2'd3) begin
                    // Last column done, stop outputting
                    outputting <= 1'b0;
                end
                else begin
                    col_idx <= col_idx + 2'd1;
                end
            end
            else if (row_found) begin
                // [Fix #4] Use combinational ready_row instead of
                //          registering row_idx and reading it same cycle.
                row_idx        <= ready_row;
                col_idx        <= 2'd1;             // next cycle outputs col 1
                outputting     <= 1'b1;

                // Output col 0 immediately using combinational ready_row
                result_o       <= reg_array[ready_row][0];
                result_valid_o <= 1'b1;
                valid_q[ready_row][0] <= 1'b0;
            end
        end
    end

endmodule
