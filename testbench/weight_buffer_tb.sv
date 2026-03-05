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

    integer dump_cycles;
    initial begin
        // 默认仅导出前 80 个周期，避免 VCD 过大
        // 可通过仿真参数覆盖：+DUMP_CYCLES=300
        if (!$value$plusargs("DUMP_CYCLES=%d", dump_cycles)) begin
            dump_cycles = 80;
        end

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

    task automatic model_reset;
        integer i, j;
        begin
            for (i = 0; i < 4; i = i + 1) begin
                for (j = 0; j < 4; j = j + 1) begin
                    m_reg_array[i][j] = '0;
                end
                m_weight_o[i] = '0;
            end
            m_id_o = '0;
            m_valid_o = 1'b0;

            prev_valid_o = 1'b0;
            valid_high_len = 0;

            cycle_cnt = 0;
            read_pulse_cnt = 0;
        end
    endtask

    task automatic model_step(
        input logic       s_rst,
        input logic [1:0] s_id,
        input logic       s_read_req,
        input logic [3:0] s_r_addr,
        input logic [3:0] s_w_addr,
        input logic       s_write_en,
        input logic [7:0] s_weight
    );
        integer i, j;
        begin
            if (s_rst) begin
                for (i = 0; i < 4; i = i + 1) begin
                    for (j = 0; j < 4; j = j + 1) begin
                        m_reg_array[i][j] = '0;
                    end
                    m_weight_o[i] = '0;
                end
                m_id_o = '0;
                m_valid_o = 1'b0;
            end
            else if (s_write_en) begin
                m_reg_array[s_w_addr[3:2]][s_w_addr[1:0]] = s_weight;
                for (i = 0; i < 4; i = i + 1) begin
                    m_weight_o[i] = '0;
                end
                m_valid_o = 1'b0;
            end
            else if (s_read_req) begin
                for (i = 0; i < 4; i = i + 1) begin
                    m_weight_o[i] = m_reg_array[s_r_addr[3:2]][i];
                end
                m_id_o = s_id;
                m_valid_o = 1'b1;
                read_pulse_cnt = read_pulse_cnt + 1;
            end
            else begin
                m_valid_o = 1'b0;
            end
        end
    endtask

    task automatic check_outputs;
        begin
            if (dut.valid_o !== m_valid_o) begin
                $error("valid_o mismatch @cycle %0d: dut=%0b exp=%0b", cycle_cnt, dut.valid_o, m_valid_o);
                $fatal;
            end
            if (dut.id_o !== m_id_o) begin
                $error("id_o mismatch @cycle %0d: dut=%0d exp=%0d", cycle_cnt, dut.id_o, m_id_o);
                $fatal;
            end
            if (dut.weight_o[0] !== m_weight_o[0] || dut.weight_o[1] !== m_weight_o[1] || dut.weight_o[2] !== m_weight_o[2] || dut.weight_o[3] !== m_weight_o[3]) begin
                $error("weight_o mismatch @cycle %0d: dut=[%0h %0h %0h %0h], exp=[%0h %0h %0h %0h]",
                       cycle_cnt,
                       dut.weight_o[0], dut.weight_o[1], dut.weight_o[2], dut.weight_o[3],
                       m_weight_o[0], m_weight_o[1], m_weight_o[2], m_weight_o[3]);
                $fatal;
            end
        end
    endtask

    task automatic check_timing;
        logic exp_valid;
        begin
            // Expected timing from DUT priority chain:
            // rst > write > read > hold
            exp_valid = (!rst) && (!write_en_i) && read_req_i;

            if (dut.valid_o !== exp_valid) begin
                $error("timing mismatch @cycle %0d: valid_o=%0b exp=%0b (rst=%0b, we=%0b, rd=%0b)",
                       cycle_cnt, dut.valid_o, exp_valid, rst, write_en_i, read_req_i);
                $fatal;
            end

            if (dut.valid_o && !prev_valid_o) begin
                valid_high_len = 1;
            end
            else if (dut.valid_o && prev_valid_o) begin
                valid_high_len = valid_high_len + 1;
            end
            else if (!dut.valid_o && prev_valid_o) begin
                valid_high_len = 0;
            end
            else begin
                valid_high_len = 0;
            end

            prev_valid_o = dut.valid_o;
        end
    endtask

    task automatic drive_and_check(
        input logic       s_rst,
        input logic [1:0] s_id,
        input logic       s_read_req,
        input logic [3:0] s_r_addr,
        input logic [3:0] s_w_addr,
        input logic       s_write_en,
        input logic [7:0] s_weight
    );
        begin
            @(negedge clk);
            rst       = s_rst;
            id_i      = s_id;
            read_req_i = s_read_req;
            r_addr_i  = s_r_addr;
            w_addr_i  = s_w_addr;
            write_en_i = s_write_en;
            weight_i  = s_weight;

            @(posedge clk);
            #1;

            model_step(s_rst, s_id, s_read_req, s_r_addr, s_w_addr, s_write_en, s_weight);
            check_outputs();
            check_timing();

            cycle_cnt = cycle_cnt + 1;

            // 达到设定周期后关闭波形导出，控制文件体积
            if (cycle_cnt == dump_cycles) begin
                $display("[INFO] waveform dump stopped at cycle=%0d", cycle_cnt);
                $dumpoff;
            end
        end
    endtask

    integer i;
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

        model_reset();

        // keep reset for 2 cycles
        drive_and_check(1'b1, 2'd0, 1'b0, 4'd0, 4'd0, 1'b0, 8'h00);
        drive_and_check(1'b1, 2'd0, 1'b0, 4'd0, 4'd0, 1'b0, 8'h00);
        drive_and_check(1'b0, 2'd0, 1'b0, 4'd0, 4'd0, 1'b0, 8'h00);

        // Fill 4x4 matrix with known pattern: row*16 + col
        for (rr = 0; rr < 4; rr = rr + 1) begin
            for (rc = 0; rc < 4; rc = rc + 1) begin
                drive_and_check(1'b0, 2'd0, 1'b0, 4'd0, {rr[1:0], rc[1:0]}, 1'b1, {rr[1:0], rc[1:0], 4'h0} + rc[7:0]);
            end
        end

        // Read all rows with different id
        drive_and_check(1'b0, 2'd1, 1'b1, 4'b00_11, 4'd0, 1'b0, 8'h00);
        drive_and_check(1'b0, 2'd0, 1'b0, 4'd0,   4'd0, 1'b0, 8'h00);
        drive_and_check(1'b0, 2'd2, 1'b1, 4'b01_00, 4'd0, 1'b0, 8'h00);
        drive_and_check(1'b0, 2'd0, 1'b0, 4'd0,   4'd0, 1'b0, 8'h00);
        drive_and_check(1'b0, 2'd3, 1'b1, 4'b10_10, 4'd0, 1'b0, 8'h00);
        drive_and_check(1'b0, 2'd0, 1'b0, 4'd0,   4'd0, 1'b0, 8'h00);
        drive_and_check(1'b0, 2'd1, 1'b1, 4'b11_01, 4'd0, 1'b0, 8'h00);
        drive_and_check(1'b0, 2'd0, 1'b0, 4'd0,   4'd0, 1'b0, 8'h00);

        // Priority test: write + read_req in same cycle => write wins, no valid pulse
        drive_and_check(1'b0, 2'd3, 1'b1, 4'b00_00, 4'b00_01, 1'b1, 8'hA5);
        // next cycle read row0 to verify updated value took effect
        drive_and_check(1'b0, 2'd3, 1'b1, 4'b00_10, 4'd0, 1'b0, 8'h00);
        drive_and_check(1'b0, 2'd0, 1'b0, 4'd0,   4'd0, 1'b0, 8'h00);

        // random stress (enough data)
        for (i = 0; i < 300; i = i + 1) begin
            drive_and_check(
                $urandom_range(0, 19) == 0,              // occasional sync reset
                $urandom_range(0, 3),
                $urandom_range(0, 1),
                $urandom_range(0, 15),
                $urandom_range(0, 15),
                $urandom_range(0, 1),
                $urandom_range(0, 255)
            );
        end

        // close any pending pulse and check final state
        drive_and_check(1'b0, 2'd0, 1'b0, 4'd0, 4'd0, 1'b0, 8'h00);
        if (dut.valid_o !== 1'b0 || valid_high_len != 0) begin
            $error("timing mismatch at end: valid pulse not closed correctly");
            $fatal;
        end

        $display("[PASS] weight_buffer_tb done. checked_cycles=%0d, read_pulses=%0d", cycle_cnt, read_pulse_cnt);
        $finish;
    end

endmodule
