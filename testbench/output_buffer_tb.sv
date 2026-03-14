`timescale 1ns/1ps

module output_buffer_tb;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in ns

    // Signals
    reg clk;
    reg rst;
    reg [17:0] data_i [3:0][3:0];
    reg valid_i [3:0][3:0];
    wire [17:0] result_o;
    wire result_valid_o;

    // Instantiate the DUT (Device Under Test)
    output_buffer dut (
        .clk(clk),
        .rst(rst),
        .data_i(data_i),
        .valid_i(valid_i),
        .result_o(result_o),
        .result_valid_o(result_valid_o)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Initialize inputs
        rst = 1;
        for (int i = 0; i < 4; i = i + 1) begin
            for (int j = 0; j < 4; j = j + 1) begin
                data_i[i][j] = 0;
                valid_i[i][j] = 0;
            end
        end

        // Apply reset
        #(2 * CLK_PERIOD);
        rst = 0;

        // Test case 1: Write and read data
        // Write data to the buffer
        for (int i = 0; i < 4; i = i + 1) begin
            for (int j = 0; j < 4; j = j + 1) begin
                data_i[i][j] = i * 4 + j + 1; // Example data
                valid_i[i][j] = 1;
            end
        end
        #(CLK_PERIOD);
        for (int i = 0; i < 4; i = i + 1) begin
            for (int j = 0; j < 4; j = j + 1) begin
                valid_i[i][j] = 0;
            end
        end

        // Wait for output
        #(20 * CLK_PERIOD);

        // End simulation
        $finish;
    end

    // Monitor outputs
    initial begin
        $monitor("Time: %0t | result_o: %0d | result_valid_o: %b", $time, result_o, result_valid_o);
    end

    // Waveform dump
    initial begin
        $dumpfile("waveform/output_buffer_tb.vcd"); // Specify the waveform file name
        $dumpvars(0, output_buffer_tb);    // Dump all variables in the testbench
    end

endmodule