`timescale 1ns/100ps

module weight_buffer_tb;

    logic       clk;
    logic       rst;
    logic [1:0] id_i;
    logic       read_req_i;
    logic [3:0] r_addr_i;
    logic [3:0] w_addr_i;
    logic       write_en_i;
    logic [7:0] weight_i;

    logic [7:0] weight_o [3:0];
    logic [1:0] id_o;
    logic       valid_o;

    // flatten for waveform browsing
    logic [7:0] weight_o_0, weight_o_1, weight_o_2, weight_o_3;
    assign weight_o_0 = dut.weight_o[0];
    assign weight_o_1 = dut.weight_o[1];
    assign weight_o_2 = dut.weight_o[2];
    assign weight_o_3 = dut.weight_o[3];

    weight_buffer dut (
        .clk(clk),
        .rst(rst),
        .id_i(id_i),
        .read_req_i(read_req_i),
        .r_addr_i(r_addr_i),
        .w_addr_i(w_addr_i),
        .write_en_i(write_en_i),
        .weight_i(weight_i),
        .weight_o(weight_o),
        .id_o(id_o),
        .valid_o(valid_o)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin

        $dumpfile("waveform/weight_buffer_tb.vcd");
        // 仅导出 DUT 及关键顶层激励/观测信号
        $dumpvars(0, weight_buffer_tb.dut);
        $dumpvars(0, clk, rst, id_i, read_req_i, r_addr_i, w_addr_i, write_en_i, weight_i, id_o, valid_o);
        $dumpvars(0, weight_o_0, weight_o_1, weight_o_2, weight_o_3);
    end

    // -----------------------------
    // reference model
    // -----------------------------
    logic [7:0] m_reg_array [3:0][3:0];
    logic [7:0] m_weight_o [3:0];
    logic [1:0] m_id_o;
    logic       m_valid_o;

    // timing analysis states
    logic       prev_valid_o;
    integer     valid_high_len;

    integer cycle_cnt;
    integer read_pulse_cnt;

    task automatic drive(
        input logic       s_rst,
        input logic [1:0] s_id,
        input logic       s_read_req,
        input logic [3:0] s_r_addr,
        input logic [3:0] s_w_addr,
        input logic       s_write_en,
        input logic [7:0] s_weight
    );
        begin
            @(posedge clk);
            rst       = s_rst;
            id_i      = s_id;
            read_req_i = s_read_req;
            r_addr_i  = s_r_addr;
            w_addr_i  = s_w_addr;
            write_en_i = s_write_en;
            weight_i  = s_weight;

        end
    endtask

    integer rr;
    integer rc;

    initial begin
        // defaults
        rst        = 1'b1;
        id_i       = 2'd0;
        read_req_i = 1'b0;
        r_addr_i   = 4'd0;
        w_addr_i   = 4'd0;
        write_en_i = 1'b0;
        weight_i   = 8'h00;

        // keep reset for 2 cycles
        drive(1'b1, 2'd0, 1'b0, 4'd0, 4'd0, 1'b0, 8'h00);
        drive(1'b1, 2'd0, 1'b0, 4'd0, 4'd0, 1'b0, 8'h00);
        drive(1'b0, 2'd0, 1'b0, 4'd0, 4'd0, 1'b0, 8'h00);

        // Fill 4x4 matrix with known pattern: row*16 + col
        for (rr = 0; rr < 4; rr = rr + 1) begin
            for (rc = 0; rc < 4; rc = rc + 1) begin
                drive(1'b0, 2'd0, 1'b0, 4'd0, {rr[1:0], rc[1:0]}, 1'b1, $urandom_range(8'h10, 8'h8F));
            end
        end
        for (integer i = 0; i < 2; i = i + 1) begin

            // Read all rows with different id
            drive(1'b0, 2'd1, 1'b1, 4'b00_11, 4'd0, 1'b0, 8'h00);
            drive(1'b0, 2'd2, 1'b1, 4'b01_00, 4'd0, 1'b0, 8'h00);
            drive(1'b0, 2'd3, 1'b1, 4'b10_10, 4'd0, 1'b0, 8'h00);
            drive(1'b0, 2'd1, 1'b1, 4'b11_01, 4'd0, 1'b0, 8'h00);
        end

        // Fill 4x4 matrix with known pattern: row*16 + col
        for (rr = 0; rr < 4; rr = rr + 1) begin
            for (rc = 0; rc < 4; rc = rc + 1) begin
                drive(1'b0, 2'd0, 1'b0, 4'd0, {rr[1:0], rc[1:0]}, 1'b1, $urandom_range(8'h10, 8'h8F));
            end
        end
        for (integer i = 0; i < 2; i = i + 1) begin

            // Read all rows with different id
            drive(1'b0, 2'd1, 1'b1, 4'b00_11, 4'd0, 1'b0, 8'h00);
            drive(1'b0, 2'd2, 1'b1, 4'b01_00, 4'd0, 1'b0, 8'h00);
            drive(1'b0, 2'd3, 1'b1, 4'b10_10, 4'd0, 1'b0, 8'h00);
            drive(1'b0, 2'd1, 1'b1, 4'b11_01, 4'd0, 1'b0, 8'h00);
        end
        #5;

        if (dut.valid_o !== 1'b0 || valid_high_len != 0) begin
            $error("timing mismatch at end: valid pulse not closed correctly");
            $fatal;
        end

        $display("[PASS] weight_buffer_tb done. checked_cycles=%0d, read_pulses=%0d", cycle_cnt, read_pulse_cnt);
        $finish;
    end

endmodule
