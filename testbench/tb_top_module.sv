`timescale 1ns/1ps

module tb_top_module;

    // Clock and reset signals
    logic clk;
    logic rst;
    logic [1:0] id_i;
    logic inst_i;
    logic [7:0] data_i;
    
    // Output signals from DUT
    logic [17:0] result_o;
    logic valid_o;
    logic [1:0] id_o;
    
    // Instantiate the Device Under Test (DUT)
    top_module dut (
        .clk(clk),
        .rst(rst),
        .id_i(id_i),
        .inst_i(inst_i),
        .data_i(data_i),
        .result_o(result_o),
        .valid_o(valid_o),
        .id_o(id_o)
    );
    
    // Clock generation: 10 MHz (period = 100 ns)
    initial begin
        clk = 1'b0;
        forever #50 clk = ~clk;  // 50 ns half period, 100 ns full period
    end
    
    // Define test matrices (4x4 matrices with 8-bit signed values in two's complement)
    // Weight matrix (row-major order)
    logic signed [7:0] weight_matrix [0:3][0:3];
    logic signed [7:0] data1_matrix [0:3][0:3];
    logic signed [7:0] data2_matrix [0:3][0:3];
    
    // Initialize matrices in initial block
    initial begin
        // Weight matrix initialization (row-major)
        weight_matrix[0][0] = 8'sh01; weight_matrix[0][1] = 8'sh02; weight_matrix[0][2] = 8'sh03; weight_matrix[0][3] = 8'sh04;
        weight_matrix[1][0] = 8'sh05; weight_matrix[1][1] = 8'sh06; weight_matrix[1][2] = 8'sh07; weight_matrix[1][3] = 8'sh08;
        weight_matrix[2][0] = 8'sh09; weight_matrix[2][1] = 8'sh0A; weight_matrix[2][2] = 8'sh0B; weight_matrix[2][3] = 8'sh0C;
        weight_matrix[3][0] = 8'sh0D; weight_matrix[3][1] = 8'sh0E; weight_matrix[3][2] = 8'sh0F; weight_matrix[3][3] = 8'sh10;
        
        // First data matrix initialization (column-major storage)
        data1_matrix[0][0] = 8'sh11; data1_matrix[0][1] = 8'sh15; data1_matrix[0][2] = 8'sh19; data1_matrix[0][3] = 8'sh1D;
        data1_matrix[1][0] = 8'sh12; data1_matrix[1][1] = 8'sh16; data1_matrix[1][2] = 8'sh1A; data1_matrix[1][3] = 8'sh1E;
        data1_matrix[2][0] = 8'sh13; data1_matrix[2][1] = 8'sh17; data1_matrix[2][2] = 8'sh1B; data1_matrix[2][3] = 8'sh1F;
        data1_matrix[3][0] = 8'sh14; data1_matrix[3][1] = 8'sh18; data1_matrix[3][2] = 8'sh1C; data1_matrix[3][3] = 8'sh20;
        
        // Second data matrix initialization (column-major storage)
        data2_matrix[0][0] = 8'sh21; data2_matrix[0][1] = 8'sh25; data2_matrix[0][2] = 8'sh29; data2_matrix[0][3] = 8'sh2D;
        data2_matrix[1][0] = 8'sh22; data2_matrix[1][1] = 8'sh26; data2_matrix[1][2] = 8'sh2A; data2_matrix[1][3] = 8'sh2E;
        data2_matrix[2][0] = 8'sh23; data2_matrix[2][1] = 8'sh27; data2_matrix[2][2] = 8'sh2B; data2_matrix[2][3] = 8'sh2F;
        data2_matrix[3][0] = 8'sh24; data2_matrix[3][1] = 8'sh28; data2_matrix[3][2] = 8'sh2C; data2_matrix[3][3] = 8'sh30;
    end
    
    // Test sequence
    initial begin
        // Initialize inputs
        rst = 1'b0;
        id_i = 2'b00;
        inst_i = 1'b0;
        data_i = 8'h00;
        
        // Apply reset
        $display("[%0t] Phase 0: Applying reset", $time);
        rst = 1'b1;
        repeat(5) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);
        
        // ------------------------------------------------------------
        // Phase 1: Write weight matrix (inst_i=1, id_i=01, row-major order)
        // ------------------------------------------------------------
        $display("[%0t] Phase 1: Writing weight matrix (row-major order)", $time);
        inst_i = 1'b1;
        id_i = 2'b01;
        
        for (int row = 0; row < 4; row++) begin
            for (int col = 0; col < 4; col++) begin
                data_i = weight_matrix[row][col];
                @(posedge clk);
                $display("[%0t]   Weight[%0d][%0d] = 0x%02h (%0d)", 
                         $time, row, col, data_i, $signed(data_i));
            end
        end
        
        // ------------------------------------------------------------
        // Phase 2: Write first data matrix (inst_i=0, id_i=01, column-major order)
        // ------------------------------------------------------------
        $display("\n[%0t] Phase 2: Writing first data matrix (column-major order)", $time);
        inst_i = 1'b0;
        id_i = 2'b01;
        
        for (int col = 0; col < 4; col++) begin
            for (int row = 0; row < 4; row++) begin
                data_i = data1_matrix[row][col];
                @(posedge clk);
                $display("[%0t]   Data1[%0d][%0d] = 0x%02h (%0d)", 
                         $time, row, col, data_i, $signed(data_i));
            end
        end
        
        // ------------------------------------------------------------
        // Phase 3: Write second data matrix (inst_i=0, id_i=10, column-major order)
        // ------------------------------------------------------------
        $display("\n[%0t] Phase 3: Writing second data matrix (column-major order)", $time);
        inst_i = 1'b0;
        id_i = 2'b10;
        
        for (int col = 0; col < 4; col++) begin
            for (int row = 0; row < 4; row++) begin
                data_i = data2_matrix[row][col];
                @(posedge clk);
                $display("[%0t]   Data2[%0d][%0d] = 0x%02h (%0d)", 
                         $time, row, col, data_i, $signed(data_i));
            end
        end
        
        // ------------------------------------------------------------
        // Phase 4: Set all inputs to zero and wait for results
        // ------------------------------------------------------------
        $display("\n[%0t] Phase 4: Setting all inputs to zero, waiting for results...", $time);
        inst_i = 1'b0;
        id_i = 2'b00;
        data_i = 8'h00;
        
        // Monitor outputs for many more cycles to capture results
        $display("[%0t] Starting result monitoring...", $time);
        for (int i = 0; i < 2000; i++) begin
            @(posedge clk);
            if (valid_o) begin
                $display("[%0t] Result: id_o=0x%02h, result_o=0x%05h (%0d)", 
                         $time, id_o, result_o, $signed(result_o));
            end
            // Add some periodic debug output
            if (i % 200 == 0) begin
                $display("[%0t] Cycle %0d: valid_o=%b, id_o=%b, result_o=%h", 
                         $time, i, valid_o, id_o, result_o);
            end
        end
        
        // End simulation
        $display("\n[%0t] Simulation completed.", $time);
        $display("Total simulation time: %0d ns", $time/1000);
        $display("Note: If no results were shown, the system may need even more cycles to compute.");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk) begin
        if (rst === 1'b0) begin
            // Add any monitoring checks here if needed
        end
    end
    
    // Initial dump of signals for waveform viewing
    initial begin
        $dumpfile("tb_top_module.vcd");
        $dumpvars(0, tb_top_module);
    end
    
endmodule