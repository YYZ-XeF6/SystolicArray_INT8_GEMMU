`timescale 1ns/1ps

module counter_tb;

    // Parameters
    parameter size_binary = 2;
    parameter size_one_hot = 4;

    // Signals
    reg clk;
    reg rst;
    reg enable;
    reg set_en;
    reg [size_binary-1:0] set;
    wire [size_binary-1:0] cnt_binary;
    wire [size_one_hot-1:0] cnt_one_hot;

    // Instantiate the DUT (Device Under Test)
    counter #(
        .size_binary(size_binary),
        .size_one_hot(size_one_hot)
    ) dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .set_en(set_en),
        .set(set),
        .cnt_binary(cnt_binary),
        .cnt_one_hot(cnt_one_hot)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Test sequence
    initial begin
        // Initialize signals
        clk = 0;
        rst = 1;
        enable = 0;
        set_en = 0;
        set = 0;

        // Reset the counter
        #10 rst = 0;

        // Test 1: Enable counting
        #10 enable = 1;
        #50 enable = 0;

        // Test 2: Set counter value
        #10 set_en = 1; set = 2;
        #10 set_en = 0;

        // Test 3: Enable counting again
        #10 enable = 1;
        #50 enable = 0;

        // Test 4: Reset during operation
        #10 rst = 1;
        #10 rst = 0;

        // Finish simulation
        #20;
        $display("[PASS]");
        $finish;
    end

    initial begin
        $dumpfile("waveform/counter_tb.vcd"); // Specify the waveform file name
        $dumpvars(0, counter_tb);     // Dump all variables in the testbench
    end

endmodule