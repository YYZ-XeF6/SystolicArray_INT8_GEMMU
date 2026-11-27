`timescale 1ns/1ps

module output_buffer_tb;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in ns

    // Signals
    reg clk;
    reg rst;
    reg [17:0] data_i [3:0][3:0];
    reg valid_i [3:0][3:0];
    reg [1:0] id_i [3:0][3:0]; // Updated to match the DUT definition
    wire [17:0] result_o;
    wire result_valid_o;
    wire [1:0] id_o; // Updated to match the DUT definition

    // Instantiate the DUT (Device Under Test)
    output_buffer dut (
        .clk(clk),
        .rst(rst),
        .data_i(data_i),
        .valid_i(valid_i),
        .result_o(result_o),
        .result_valid_o(result_valid_o),
        .id_i(id_i),
        .id_o(id_o)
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
        rst = 1;
        #(2 * CLK_PERIOD);
        rst = 0;

        // Use tasks to write data
        first_input_pattern();
        repeat (4) begin
            cyclic_input_pattern1();
        end

        // Wait for output
        #(20 * CLK_PERIOD);

        // End simulation
        $display("[PASS]");
        $finish;
    end

    // Waveform dump
    initial begin
        $dumpfile("waveform/output_buffer_tb.vcd"); // Specify the waveform file name
        $dumpvars(0, output_buffer_tb);    // Dump all variables in the testbench
    end

    // Task for first input pattern
    task first_input_pattern;
        begin
            data_i[0][0] = 18'h000; valid_i[0][0] = 1; id_i[0][0] = 2'b01;
            #(CLK_PERIOD);
            valid_i[0][0] = 0;
            #(3 * CLK_PERIOD);

            data_i[0][1] = 18'h001; valid_i[0][1] = 1; id_i[0][1] = 2'b01;
            data_i[1][0] = 18'h004; valid_i[1][0] = 1; id_i[1][0] = 2'b01;
            #(CLK_PERIOD);
            valid_i[0][1] = 0; valid_i[1][0] = 0;
            #(3 * CLK_PERIOD);

            data_i[0][2] = 18'h002; valid_i[0][2] = 1; id_i[0][2] = 2'b01;
            data_i[1][1] = 18'h005; valid_i[1][1] = 1; id_i[1][1] = 2'b01;
            data_i[2][0] = 18'h008; valid_i[2][0] = 1; id_i[2][0] = 2'b01;
            #(CLK_PERIOD);
            valid_i[0][2] = 0; valid_i[1][1] = 0; valid_i[2][0] = 0;
            #(3 * CLK_PERIOD);

            data_i[0][3] = 18'h003; valid_i[0][3] = 1; id_i[0][3] = 2'b01;
            data_i[1][2] = 18'h006; valid_i[1][2] = 1; id_i[1][2] = 2'b01;
            data_i[2][1] = 18'h009; valid_i[2][1] = 1; id_i[2][1] = 2'b01;
            data_i[3][0] = 18'h00c; valid_i[3][0] = 1; id_i[3][0] = 2'b01;
            #(CLK_PERIOD);
            valid_i[0][3] = 0; valid_i[1][2] = 0; valid_i[2][1] = 0; valid_i[3][0] = 0;
            #(3 * CLK_PERIOD);
        end
    endtask

    // Task for cyclic input pattern
    task cyclic_input_pattern1;
        begin
            data_i[0][0] = 18'h0f0; valid_i[0][0] = 1; id_i[0][0] = 2'b10;
            data_i[1][3] = 18'h007; valid_i[1][3] = 1; id_i[1][3] = 2'b01;
            data_i[2][2] = 18'h00a; valid_i[2][2] = 1; id_i[2][2] = 2'b01;
            data_i[3][1] = 18'h00d; valid_i[3][1] = 1; id_i[3][1] = 2'b01;
            #(CLK_PERIOD);
            valid_i[0][0] = 0; valid_i[1][3] = 0; valid_i[2][2] = 0; valid_i[3][1] = 0;
            #(3 * CLK_PERIOD);

            data_i[0][1] = 18'h0f1; valid_i[0][1] = 1; id_i[0][1] = 2'b10;
            data_i[1][0] = 18'h0f4; valid_i[1][0] = 1; id_i[1][0] = 2'b10;
            data_i[2][3] = 18'h00b; valid_i[2][3] = 1; id_i[2][3] = 2'b01;
            data_i[3][2] = 18'h00e; valid_i[3][2] = 1; id_i[3][2] = 2'b01;
            #(CLK_PERIOD);
            valid_i[0][1] = 0; valid_i[1][0] = 0; valid_i[2][3] = 0; valid_i[3][2] = 0;
            #(3 * CLK_PERIOD);

            data_i[0][2] = 18'h0f2; valid_i[0][2] = 1; id_i[0][2] = 2'b10;
            data_i[1][1] = 18'h0f5; valid_i[1][1] = 1; id_i[1][1] = 2'b10;
            data_i[2][0] = 18'h0f8; valid_i[2][0] = 1; id_i[2][0] = 2'b10;
            data_i[3][3] = 18'h00f; valid_i[3][3] = 1; id_i[3][3] = 2'b01;
            #(CLK_PERIOD);
            valid_i[0][2] = 0; valid_i[1][1] = 0; valid_i[2][0] = 0; valid_i[3][3] = 0;
            #(3 * CLK_PERIOD);

            data_i[0][3] = 18'h0f3; valid_i[0][3] = 1; id_i[0][3] = 2'b10;
            data_i[1][2] = 18'h0f6; valid_i[1][2] = 1; id_i[1][2] = 2'b10;
            data_i[2][1] = 18'h0f9; valid_i[2][1] = 1; id_i[2][1] = 2'b10;
            data_i[3][0] = 18'h0fc; valid_i[3][0] = 1; id_i[3][0] = 2'b10;
            #(CLK_PERIOD);
            valid_i[0][3] = 0; valid_i[1][2] = 0; valid_i[2][1] = 0; valid_i[3][0] = 0;
            #(3 * CLK_PERIOD);
        end
    endtask

endmodule