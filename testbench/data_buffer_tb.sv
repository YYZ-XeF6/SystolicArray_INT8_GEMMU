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

    task automatic model_reset;
        integer i;
        begin
            for (i = 0; i < 4; i = i + 1) begin
                m_reg_array[i] = '0;
                m_data_o[i]    = '0;
            end
            m_valid_q   = '0;
            m_hold_cnt  = '0;
            m_id_o      = '0;
            m_valid_o   = 1'b0;
            m_flush_pulse = 1'b0;
            pass_cycle_cnt = 0;
            flush_cnt      = 0;
            cycle_idx      = 0;

            prev_valid_o = 1'b0;
            high_len_cnt = 0;
            hold_id_ref  = '0;
            for (i = 0; i < 4; i = i + 1) begin
                hold_data_ref[i] = '0;
            end
        end
    endtask

    task automatic model_step(
        input logic       s_write_en,
        input logic       s_valid,
        input logic [1:0] s_addr,
        input logic [7:0] s_data,
        input logic [1:0] s_id
    );
        logic [3:0] valid_nxt;
        logic [7:0] reg_nxt [3:0];
        integer i;
        begin
            m_flush_pulse = 1'b0;
            valid_nxt = m_valid_q;
            for (i = 0; i < 4; i = i + 1) begin
                reg_nxt[i] = m_reg_array[i];
            end

            if (s_write_en && s_valid) begin
                reg_nxt[s_addr]  = s_data;
                valid_nxt[s_addr] = 1'b1;
            end

            for (i = 0; i < 4; i = i + 1) begin
                m_reg_array[i] = reg_nxt[i];
            end

            if (s_write_en && s_valid && (&valid_nxt)) begin
                for (i = 0; i < 4; i = i + 1) begin
                    m_data_o[i] = reg_nxt[i];
                end
                m_id_o     = s_id;
                m_valid_o  = 1'b1;
                m_valid_q  = '0;
                m_hold_cnt = 2'd3;
                m_flush_pulse = 1'b1;
                flush_cnt  = flush_cnt + 1;
            end
            else begin
                m_valid_q = valid_nxt;
                if (m_hold_cnt != 2'd0) begin
                    m_valid_o  = 1'b1;
                    m_hold_cnt = m_hold_cnt - 2'd1;
                end
                else begin
                    m_valid_o  = 1'b0;
                    m_hold_cnt = 2'd0;
                end
            end
        end
    endtask

    task automatic check_timing_protocol;
        begin
            // rising edge of valid_o must coincide with flush cycle
            if (dut.valid_o && !prev_valid_o) begin
                if (!m_flush_pulse) begin
                    $error("timing mismatch @cycle %0d: valid_o rises without flush event", cycle_idx);
                    $fatal;
                end
                high_len_cnt = 1;
                hold_id_ref  = dut.id_o;
                hold_data_ref[0] = dut.data_o[0];
                hold_data_ref[1] = dut.data_o[1];
                hold_data_ref[2] = dut.data_o[2];
                hold_data_ref[3] = dut.data_o[3];
            end
            else if (dut.valid_o && prev_valid_o) begin
                high_len_cnt = high_len_cnt + 1;
                // while valid_o is high, output payload must remain stable
                if (dut.id_o !== hold_id_ref ||
                    dut.data_o[0] !== hold_data_ref[0] ||
                    dut.data_o[1] !== hold_data_ref[1] ||
                    dut.data_o[2] !== hold_data_ref[2] ||
                    dut.data_o[3] !== hold_data_ref[3]) begin
                    $error("timing mismatch @cycle %0d: payload changed during valid_o high window", cycle_idx);
                    $fatal;
                end
            end
            else if (!dut.valid_o && prev_valid_o) begin
                // valid_o high width must be exactly 4 cycles
                if (high_len_cnt != 4) begin
                    $error("timing mismatch @cycle %0d: valid_o high width=%0d, expected=4", cycle_idx, high_len_cnt);
                    $fatal;
                end
                high_len_cnt = 0;
            end
            else begin
                high_len_cnt = 0;
            end

            prev_valid_o = dut.valid_o;
        end
    endtask

    task automatic check_outputs;
        begin
            if (dut.valid_o !== m_valid_o) begin
                $error("valid_o mismatch: dut=%0b, exp=%0b", dut.valid_o, m_valid_o);
                $fatal;
            end
            if (dut.id_o !== m_id_o) begin
                $error("id_o mismatch: dut=%0d, exp=%0d", dut.id_o, m_id_o);
                $fatal;
            end
            if (dut.data_o[0] !== m_data_o[0] || dut.data_o[1] !== m_data_o[1] || dut.data_o[2] !== m_data_o[2] || dut.data_o[3] !== m_data_o[3]) begin
                $error("data_o mismatch: dut=[%0h %0h %0h %0h], exp=[%0h %0h %0h %0h]",
                       dut.data_o[0], dut.data_o[1], dut.data_o[2], dut.data_o[3],
                       m_data_o[0], m_data_o[1], m_data_o[2], m_data_o[3]);
                $fatal;
            end
        end
    endtask

    task automatic drive_and_check(
        input logic       s_write_en,
        input logic       s_valid,
        input logic [1:0] s_addr,
        input logic [7:0] s_data,
        input logic [1:0] s_id
    );
        begin
            @(negedge clk);
            write_en_i = s_write_en;
            valid_i    = s_valid;
            addr_i     = s_addr;
            data_i     = s_data;
            id_i       = s_id;

            @(posedge clk);
            #1;

            model_step(s_write_en, s_valid, s_addr, s_data, s_id);
            check_outputs();
            check_timing_protocol();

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

        model_reset();

        // reset phase
        repeat (2) @(posedge clk);
        #1;
        rst = 1'b0;

        // directed case A
        drive_and_check(1'b1, 1'b1, 2'd0, 8'h11, 2'd1);
        drive_and_check(1'b1, 1'b1, 2'd2, 8'h22, 2'd1);
        drive_and_check(1'b1, 1'b1, 2'd1, 8'h33, 2'd1);
        drive_and_check(1'b1, 1'b1, 2'd3, 8'h44, 2'd1); // flush
        drive_and_check(1'b0, 1'b0, 2'd0, 8'h00, 2'd0);
        drive_and_check(1'b0, 1'b0, 2'd0, 8'h00, 2'd0);
        drive_and_check(1'b0, 1'b0, 2'd0, 8'h00, 2'd0);
        drive_and_check(1'b0, 1'b0, 2'd0, 8'h00, 2'd0);

        // directed case B: overwrite same addr before flush
        drive_and_check(1'b1, 1'b1, 2'd0, 8'hAA, 2'd2);
        drive_and_check(1'b1, 1'b1, 2'd0, 8'hAB, 2'd2);
        drive_and_check(1'b1, 1'b1, 2'd1, 8'hBC, 2'd2);
        drive_and_check(1'b1, 1'b1, 2'd2, 8'hCD, 2'd2);
        drive_and_check(1'b1, 1'b1, 2'd3, 8'hDE, 2'd2); // flush

        // random stress: enough data
        // 400 cycles with random write/valid/addr/id/data
        for (i = 0; i < 400; i = i + 1) begin
            r_we    = $urandom_range(0, 1);
            r_valid = $urandom_range(0, 1);
            r_addr  = $urandom_range(0, 3);
            r_id    = $urandom_range(0, 3);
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
