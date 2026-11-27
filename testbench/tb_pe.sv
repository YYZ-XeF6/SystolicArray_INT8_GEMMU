`timescale 1ns/1ps
`include "src/pe.sv"
module tb_pe;

    // Parameters from defines.sv
    parameter DATA_WIDTH   = 8;
    parameter OUTPUT_WIDTH = 18;

    // Clock and reset
    reg clk;
    reg rst;

    // Inputs
    reg valid_i;
    reg [DATA_WIDTH-1:0] a_i;
    reg [DATA_WIDTH-1:0] b_i;

    // Outputs
    wire [DATA_WIDTH-1:0] a_o;
    wire [DATA_WIDTH-1:0] b_o;
    wire [OUTPUT_WIDTH-1:0] result_o;
    reg prop_valid;
    reg result_enable;

    // Instantiate the PE module (use the corrected version)
    pe u_pe (
        .clk      (clk),
        .rst      (rst),
        .valid_i  (valid_i),
        .prop_valid  (prop_valid),
        .a_i      (a_i),
        .b_i      (b_i),
        .a_o      (a_o),
        .b_o      (b_o),
        .result_o (result_o),
        .result_enable(result_enable)
    );

    // Clock generation (100 MHz)
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Test stimulus
    initial begin
        // Initialize inputs
        rst     = 1'b1;
        valid_i = 1'b0;
        a_i     = 8'b0;
        b_i     = 8'b0;

        // Apply reset
        #20;
        rst = 1'b0;
        #10;

        valid_i = 1'b1;
        a_i = 8'b00000101; // 5
        b_i = 8'b00000011; // 3
        #10;
        valid_i = 1'b0;
        // Wait for 4 cycles (40 ns) for result
        #30;
        valid_i = 1'b1;
        a_i = 8'b11111010; // -6
        b_i = 8'b00000011; // 3
        #5;

        #5;
        valid_i = 1'b0;
        #30;
        valid_i = 1'b1;
        a_i = 8'b11110111; // -9
        b_i = 8'b11111101; // -3
        #5;

        #5;
        valid_i = 1'b0;
        #30;
        valid_i = 1'b1;
        a_i = 8'b10000000; // -128
        b_i = 8'b00000010; // 2
        #10;
        valid_i = 1'b0;
        // Finish simulation
        #100

        $finish;
    end

    // Monitor signals
    initial begin
        $monitor("[%0t] clk=%b rst=%b valid_i=%b a_i=%b b_i=%b result_o=%b",
                 $time, clk, rst, valid_i, a_i, b_i, result_o);
    end

    // Dump VCD for waveform viewing
    initial begin
        $dumpfile("tb_pe.vcd");
        $dumpvars(0, tb_pe);
    end

endmodule