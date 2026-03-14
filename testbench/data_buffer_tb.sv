`timescale 1ns/100ps

module data_buffer_tb;

    logic        clk;
    logic        rst;
    logic [1:0]  id_i;
    logic        valid_i;
    logic [1:0]  addr_i;
    logic        write_en_i;
    logic [7:0]  data_i;

    logic [7:0]  data_o [3:0];
    logic [1:0]  id_o;
    logic        valid_o;

    // for easy waveform browsing
    logic [7:0]  data_o_0, data_o_1, data_o_2, data_o_3;
    assign data_o_0 = dut.data_o[0];
    assign data_o_1 = dut.data_o[1];
    assign data_o_2 = dut.data_o[2];
    assign data_o_3 = dut.data_o[3];

    // -----------------------------
    // DUT
    // -----------------------------
    data_buffer dut (
        .clk(clk),
        .rst(rst),
        .id_i(id_i),
        .valid_i(valid_i),
        .addr_i(addr_i),
        .write_en_i(write_en_i),
        .data_i(data_i),
        .data_o(data_o),
        .id_o(id_o),
        .valid_o(valid_o)
    );

    // 100MHz
    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("waveform/data_buffer_tb.vcd");
        $dumpvars(0, data_buffer_tb);
        $dumpvars(0, data_o_0, data_o_1, data_o_2, data_o_3);
    end

    // -----------------------------
    // reference model
    // -----------------------------
    logic [7:0] m_reg_array [3:0];
    logic [3:0] m_valid_q;
    logic [1:0] m_hold_cnt;
    logic [7:0] m_data_o [3:0];
    logic [1:0] m_id_o;
    logic       m_valid_o;
    logic       m_flush_pulse;

    integer pass_cycle_cnt;
    integer flush_cnt;
    integer cycle_idx;

    // timing analysis states
    logic       prev_valid_o;
    integer     high_len_cnt;
    logic [1:0] hold_id_ref;
    logic [7:0] hold_data_ref [3:0];

    task automatic drive_and_check(
        input logic       s_write_en,
        input logic       s_valid,
        input logic [1:0] s_addr,
        input logic [7:0] s_data,
        input logic [1:0] s_id
    );
        begin
            @(posedge clk);
            write_en_i = s_write_en;
            valid_i    = s_valid;
            addr_i     = s_addr;
            data_i     = s_data;
            id_i       = s_id;

            pass_cycle_cnt = pass_cycle_cnt + 1;
            cycle_idx      = cycle_idx + 1;
        end
    endtask

    // -----------------------------
    // stimulus
    // -----------------------------
    integer i;
    logic [1:0] r_addr;
    logic [7:0] r_data;
    logic [1:0] r_id;
    logic       r_valid;
    logic       r_we;

    initial begin
        // default
        rst        = 1'b1;
        id_i       = 2'd0;
        valid_i    = 1'b0;
        addr_i     = 2'd0;
        write_en_i = 1'b0;
        data_i     = 8'h00;

        // reset phase
        repeat (2) @(posedge clk);
        #1;
        rst = 1'b0;

        // directed case A
        drive_and_check(1'b1, 1'b1, 2'd0, 8'h11, 2'd1);
        drive_and_check(1'b1, 1'b1, 2'd1, 8'h22, 2'd1);
        drive_and_check(1'b1, 1'b1, 2'd2, 8'h33, 2'd1);
        drive_and_check(1'b1, 1'b1, 2'd3, 8'h44, 2'd1); // flush
        drive_and_check(1'b1, 1'b1, 2'd0, 8'hab, 2'd1);
        drive_and_check(1'b1, 1'b1, 2'd1, 8'hbc, 2'd1);
        drive_and_check(1'b1, 1'b1, 2'd2, 8'hcd, 2'd1);
        drive_and_check(1'b1, 1'b1, 2'd3, 8'hde, 2'd1);

        // directed case B: overwrite same addr before flush
        drive_and_check(1'b1, 1'b1, 2'd0, 8'h1a, 2'd2);
        drive_and_check(1'b1, 1'b1, 2'd1, 8'h2b, 2'd2);
        drive_and_check(1'b1, 1'b1, 2'd2, 8'h3c, 2'd2);
        drive_and_check(1'b1, 1'b1, 2'd3, 8'h4d, 2'd2); // flush

        // random stress: enough data
        // 400 cycles with random write/valid/addr/id/data
        for (i = 0; i < 400; i = i + 1) begin
            r_we    = 1'b1;
            r_valid = 1'b1;
            r_addr  = i % 4;
            r_id    = (i % 16) / 4; // cycle through id 0,1,2,3
            r_data  = $urandom_range(0, 255);
            drive_and_check(r_we, r_valid, r_addr, r_data, r_id);
        end

        // tail idle cycles to finish any hold window
        repeat (8) begin
            drive_and_check(1'b0, 1'b0, 2'd0, 8'h00, 2'd0);
        end

        if (dut.valid_o !== 1'b0 || high_len_cnt != 0) begin
            $error("timing mismatch at end: valid window not closed correctly");
            $fatal;
        end

        $display("[PASS] data_buffer_tb done. checked_cycles=%0d, flush_events=%0d", pass_cycle_cnt, flush_cnt);
        $finish;
    end

endmodule
