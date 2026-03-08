`timescale 1ns/1ps
`include "src/systolic_array.sv"

// !!!generate by ai, a lot of useless code, please check the waveform chart in Vaporview.

module tb_final_complete;

    // Parameters
    parameter CLK_PERIOD = 10; // 100 MHz

    // Signals
    reg clk;
    reg rst;
    reg [31:0] data_i;
    reg [31:0] weight_i;
    reg data_valid;
    reg weight_valid;
    reg [1:0] id;
    
    wire [17:0] sa_result_o [0:3][0:3];
    wire [1:0] id_o_array [0:3];
    reg sa_result_enable [0:3][0:3];

    // Instantiate DUT
    systolic_array dut (
        .data_i(data_i),
        .weight_i(weight_i),
        .clk(clk),
        .rst(rst),
        .data_valid(data_valid),
        .weight_valid(weight_valid),
        .id(id),
        .sa_result_o(sa_result_o),
        .sa_result_enable(sa_result_enable),
        .id_o_array(id_o_array)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    // Reset generation
    initial begin
        rst = 1;
        repeat(5) @(negedge clk); // 在下降沿释放reset
        rst = 0;
        $display("==========================================");
        $display("Systolic Array Testbench - Complete");
        $display("Reset released at time %t", $time);
        $display("Input data updates on falling edge");
        $display("==========================================");
    end

    // Test matrices
    reg signed [7:0] A [0:3][0:11];
    reg signed [7:0] B [0:11][0:3];
    reg signed [17:0] expected [0:3][0:3];
    
    // Initialize matrices and compute expected results
    integer init_i, init_j, init_k;
    initial begin
        // Initialize A matrix
        A[0][0] = 8'b00000001; A[0][1] = 8'b00000010; A[0][2] = 8'b00000011; A[0][3] = 8'b00000100;
        A[1][0] = 8'b00000010; A[1][1] = 8'b00000011; A[1][2] = 8'b00000100; A[1][3] = 8'b00000101;
        A[2][0] = 8'b00000011; A[2][1] = 8'b00000100; A[2][2] = 8'b00000101; A[2][3] = 8'b00000110;
        A[3][0] = 8'b00000100; A[3][1] = 8'b00000101; A[3][2] = 8'b00000110; A[3][3] = 8'b00000111;

        A[0][4] = 8'b10000000; A[0][5] = 8'b01111111; A[0][6] = 8'b00010111; A[0][7] = 8'b00111000;
        A[1][4] = 8'b00001010; A[1][5] = 8'b00010100; A[1][6] = 8'b00011110; A[1][7] = 8'b00101000;
        A[2][4] = 8'b01110000; A[2][5] = 8'b10111110; A[2][6] = 8'b01001110; A[2][7] = 8'b01011100;
        A[3][4] = 8'b10111100; A[3][5] = 8'b00111010; A[3][6] = 8'b00011111; A[3][7] = 8'b11110010;

        A[0][8] = 8'b00000000; A[1][9] = 8'b00000000; A[2][10] = 8'b00000000; A[3][11] = 8'b00000000;
        A[1][8] = 8'b00000000; A[1][9] = 8'b00000000; A[1][10] = 8'b00000000; A[1][11] = 8'b00000000;
        A[2][8] = 8'b00000000; A[2][9] = 8'b00000000; A[2][10] = 8'b00000000; A[2][11] = 8'b00000000;
        A[3][8] = 8'b00000000; A[3][9] = 8'b00000000; A[3][10] = 8'b00000000; A[3][11] = 8'b00000000;
        // Initialize B matrix (identity matrix)
        B[0][0] = 8'b00000001; B[0][1] = 8'b0; B[0][2] = 8'b0; B[0][3] = 8'b0;
        B[1][0] = 8'b0; B[1][1] = 8'b00000001; B[1][2] = 8'b0; B[1][3] = 8'b0;
        B[2][0] = 8'b0; B[2][1] = 8'b0; B[2][2] = 8'b00000001; B[2][3] = 8'b0;
        B[3][0] = 8'b0; B[3][1] = 8'b0; B[3][2] = 8'b0; B[3][3] = 8'b00000001;

        B[4][0] = 8'b00001101; B[4][1] = 8'b00000111; B[4][2] = 8'b11110111; B[4][3] = 8'b10011110;
        B[5][0] = 8'b00000001; B[5][1] = 8'b00001100; B[5][2] = 8'b00010010; B[5][3] = 8'b01001100;
        B[6][0] = 8'b00000001; B[6][1] = 8'b00000011; B[6][2] = 8'b00010101; B[6][3] = 8'b01101010;
        B[7][0] = 8'b00000001; B[7][1] = 8'b01000001; B[7][2] = 8'b11100000; B[7][3] = 8'b11110111;

        B[8][0] = 8'b00000000; B[8][1] = 8'b00000000; B[8][2] = 8'b00000000; B[8][3] = 8'b00000000;
        B[9][0] = 8'b00000000; B[9][1] = 8'b00000000; B[9][2] = 8'b00000000; B[9][3] = 8'b00000000;
        B[10][0] = 8'b00000000; B[10][1] = 8'b00000000; B[10][2] = 8'b00000000; B[10][3] = 8'b00000000;
        B[11][0] = 8'b00000000; B[11][1] = 8'b00000000; B[11][2] = 8'b00000000; B[11][3] = 8'b00000000;
        
        // Compute expected C = A * B
        for (init_i = 0; init_i < 4; init_i = init_i + 1) begin
            for (init_j = 0; init_j < 4; init_j = init_j + 1) begin
                expected[init_i][init_j] = 0;
                for (init_k = 0; init_k < 4; init_k = init_k + 1) begin
                    expected[init_i][init_j] = expected[init_i][init_j] + A[init_i][init_k] * B[init_k][init_j];
                end
            end
        end
        
        // Display matrices
        $display("\n[Matrix A] 4x4 signed 8-bit:");
        for (init_i = 0; init_i < 4; init_i = init_i + 1) begin
            $write("  Row %0d: ", init_i);
            for (init_j = 0; init_j < 4; init_j = init_j + 1) begin
                $write("%4d", A[init_i][init_j]);
            end
            $display("");
        end
        
        $display("\n[Matrix B] 4x4 identity matrix:");
        for (init_i = 0; init_i < 4; init_i = init_i + 1) begin
            $write("  Row %0d: ", init_i);
            for (init_j = 0; init_j < 4; init_j = init_j + 1) begin
                $write("%4d", B[init_i][init_j]);
            end
            $display("");
        end
        
        $display("\n[Expected Result] C = A * B (18-bit signed):");
        for (init_i = 0; init_i < 4; init_i = init_i + 1) begin
            $write("  Row %0d: ", init_i);
            for (init_j = 0; init_j < 4; init_j = init_j + 1) begin
                $write("%6d", expected[init_i][init_j]);
            end
            $display("");
        end
        $display("");
    end

    // Main test sequence
    integer cycle;
    integer input_group;
    
    initial begin
        // Initialize inputs
        data_i = 32'b0;
        weight_i = 32'b0;
        data_valid = 0;
        weight_valid = 0;
        id = 2'b0;
        cycle = 0;
        
        // Wait for reset release
        wait(rst == 0);
        repeat(10) @(negedge clk); // 等待几个下降沿
        
        $display("\n" + "="*60);
        $display("Starting test sequence...");
        $display("Specification:");
        $display("  - data_i and weight_i: 4 signed 8-bit numbers");
        $display("  - LSB: column 1, MSB: column 4");
        $display("  - Each input group: 4 cycles");
        $display("  - Cycle 0: data_valid=1, weight_valid=1");
        $display("  - Cycles 1-3: data_valid=0, weight_valid=0");
        $display("  - Inputs update on falling edge");
        $display("="*60);
        
        // Feed 4 input groups (for 4x4 matrix multiplication)
        // For systolic array, we need to feed rows of A and columns of B
        // Let's feed row i of A as data_i, and column j of B as weight_i
        
        for (input_group = 0; input_group < 12; input_group = input_group + 1) begin
            // Group i: feed row i of A and column i of B (identity matrix)
            
            // Wait for falling edge to update inputs
            @(negedge clk);
            
            // Prepare data_i (row i of A)
            // LSB is column 1, MSB is column 4
            data_i = {A[3][input_group], A[2][input_group], A[1][input_group], A[0][input_group]};
            
            // Prepare weight_i (column i of B)
            // For identity matrix, column i has 1 at position i, 0 elsewhere
            weight_i = 32'b0;
            case (input_group)
                0: weight_i = {B[0][3],B[0][2],B[0][1],B[0][0]};   // Column 0: [1,0,0,0] -> LSB=1
                1: weight_i = {B[1][3],B[1][2],B[1][1],B[1][0]};  // Column 1: [0,1,0,0] 
                2: weight_i = {B[2][3],B[2][2],B[2][1],B[2][0]}; // Column 2: [0,0,1,0]
                3: weight_i = {B[3][3],B[3][2],B[3][1],B[3][0]}; // Column 3: [0,0,0,1]
                4: weight_i = {B[4][3],B[4][2],B[4][1],B[4][0]}; // Column 4: [14, -1, -9, -98]
                5: weight_i = {B[5][3],B[5][2],B[5][1],B[5][0]}; // Column 5: [0, 1, 18, 76]
                6: weight_i = {B[6][3],B[6][2],B[6][1],B[6][0]}; // Column 6: [0, 0, 21, 106]
                7: weight_i = {B[7][3],B[7][2],B[7][1],B[7][0]}; // Column 7: [0, 65, -32, -9]
                8: weight_i = {B[8][3],B[8][2],B[8][1],B[8][0]}; // Column 8: [0, 0, 0, 0]
                9: weight_i = {B[9][3],B[9][2],B[9][1],B[9][0]}; // Column 9: [0, 0, 0, 0]
                10: weight_i = {B[10][3],B[10][2],B[10][1],B[10][0]}; // Column 10: [0, 0, 0, 0]
                11: weight_i = {B[11][3],B[11][2],B[11][1],B[11][0]}; // Column 11: [0, 0, 0, 0]
            endcase
            // First cycle of 4-cycle group: valid = 1
            data_valid = 1;
            weight_valid = 1;
            case(input_group)
                0: id = 2'b01;
                1: id = 2'b01;
                2: id = 2'b01;
                3: id = 2'b01;
                4: id = 2'b10;
                5: id = 2'b10;
                6: id = 2'b10;
                7: id = 2'b10;
                8: id = 2'b00;
                9: id = 2'b00;
                10: id = 2'b00;
                11: id = 2'b00;
                default: id = 2'b00; // For extra groups, just use id=0
            endcase
            // Print input information
            $display("\n[Cycle %3d] Input Group %0d (valid=1):", cycle, input_group);
            $display("  data_i    = %08h", data_i);
            $display("  weight_i  = %08h", weight_i);
            $display("  Data:     %4d %4d %4d %4d", 
                     $signed(data_i[7:0]), $signed(data_i[15:8]), 
                     $signed(data_i[23:16]), $signed(data_i[31:24]));
            $display("  Weight:   %4d %4d %4d %4d", 
                     $signed(weight_i[7:0]), $signed(weight_i[15:8]), 
                     $signed(weight_i[23:16]), $signed(weight_i[31:24]));
            
            cycle = cycle + 1;
            
            // Next 3 cycles: valid = 0
            repeat(3) begin
                @(negedge clk);
                data_valid = 0;
                weight_valid = 0;
                
                // Print cycle info (less verbose)
                if (cycle % 4 == 0) begin
                    $display("[Cycle %3d] Input Group %0d (valid=0)", cycle, input_group);
                end
                
                cycle = cycle + 1;
            end

        end
        
        // After feeding all inputs, continue with zeros
        @(negedge clk);
        data_i = 32'b0;
        weight_i = 32'b0;
        data_valid = 0;
        weight_valid = 0;
        
        $display("\n" + "="*60);
        $display("Input feeding complete at cycle %0d", cycle);
        $display("Now waiting for results...");
        $display("Each output takes 16 cycles to compute");
        $display("="*60);
        data_valid = 1;
        weight_valid = 1;
        // Run for many cycles to see all outputs
        // 4x4 matrix multiplication: up to 16 cycles for computation
        // Let's run for 100 cycles total
        while (cycle < 100) begin
            @(negedge clk);
            cycle = cycle + 1;
        end
        
        $display("\n" + "="*60);
        $display("Simulation complete at cycle %0d", cycle);
        $display("="*60);
        #2000;
        $finish;
    end

    // Monitor for result outputs - on positive edge
    integer i, j;
    integer result_detected;
    integer total_results;
    
    always @(posedge clk) begin
        if (rst == 0) begin
            result_detected = 0;
            
            // Check all enable signals
            for (i = 0; i < 4; i = i + 1) begin
                for (j = 0; j < 4; j = j + 1) begin
                    if (sa_result_enable[i][j] === 1'b1) begin
                        result_detected = 1;
                    end
                end
            end
            
            if (result_detected) begin
                $display("\n[Cycle %3d] RESULTS:", cycle);
                $display("  Enable Matrix:");
                for (i = 0; i < 4; i = i + 1) begin
                    $write("    Row %0d: ", i);
                    for (j = 0; j < 4; j = j + 1) begin
                        $write("%b", sa_result_enable[i][j]);
                    end
                    $display("");
                end
                
                $display("  Result Values:");
                for (i = 0; i < 4; i = i + 1) begin
                    $write("    Row %0d: ", i);
                    for (j = 0; j < 4; j = j + 1) begin
                        if (sa_result_enable[i][j]) begin
                            $write("[%6d] ", $signed(sa_result_o[i][j]));
                        end else begin
                            $write("  ----  ");
                        end
                    end
                    $display("");
                end
                total_results = total_results + 1;
            end
        end
    end

    // Also print a summary every 16 cycles
    integer enable_count;
    always @(posedge clk) begin
        if (rst == 0 && (cycle % 16 == 0) && cycle > 0) begin
            enable_count = 0;
            for (i = 0; i < 4; i = i + 1) begin
                for (j = 0; j < 4; j = j + 1) begin
                    if (sa_result_enable[i][j] === 1'b1) begin
                        enable_count = enable_count + 1;
                    end
                end
            end
            $display("[Cycle %3d] Status: %0d/16 outputs enabled", cycle, enable_count);
        end
    end

    // Final summary
    integer final_i, final_j;
    integer final_enable_count;
    integer correct_count;
    
    initial begin
        #2000000; // Wait for simulation to complete
        
        $display("\n" + "="*60);
        $display("FINAL VERIFICATION");
        $display("="*60);
        
        final_enable_count = 0;
        correct_count = 0;
        
        $display("\nFinal Result Matrix:");
        for (final_i = 0; final_i < 4; final_i = final_i + 1) begin
            $write("  Row %0d: ", final_i);
            for (final_j = 0; final_j < 4; final_j = final_j + 1) begin
                if (sa_result_enable[final_i][final_j]) begin
                    $write("[%6d] ", $signed(sa_result_o[final_i][final_j]));
                    final_enable_count = final_enable_count + 1;
                    
                    // Check if result matches expected
                    if ($signed(sa_result_o[final_i][final_j]) === expected[final_i][final_j]) begin
                        correct_count = correct_count + 1;
                    end
                end else begin
                    $write("  ----  ");
                end
            end
            $display("");
        end
        
        $display("\nExpected Result Matrix:");
        for (final_i = 0; final_i < 4; final_i = final_i + 1) begin
            $write("  Row %0d: ", final_i);
            for (final_j = 0; final_j < 4; final_j = final_j + 1) begin
                $write("[%6d] ", expected[final_i][final_j]);
            end
            $display("");
        end
        
        $display("\nVerification Results:");
        $display("  Total results generated: %0d/16", final_enable_count);
        $display("  Correct results: %0d/16", correct_count);
        
        if (final_enable_count == 0) begin
            $display("  ERROR: No results generated!");
        end else if (correct_count == 16) begin
            $display("  SUCCESS: All results are correct!");
        end else begin
            $display("  WARNING: Only %0d results are correct", correct_count);
        end
        
        $display("\n" + "="*60);
        $display("Testbench completed at time %t", $time);
        $display("="*60);
        #100;
        $finish;
    end
    initial begin
        $dumpfile("tb_final_complete.vcd");
        $dumpvars(0, tb_final_complete);
    end
endmodule