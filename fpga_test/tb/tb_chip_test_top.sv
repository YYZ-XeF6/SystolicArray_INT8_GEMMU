// ============================================================================
// tb_chip_test_top —— 测试平台自检(iverilog 可跑)
// ============================================================================
// 目的:验证"测试平台本身"的 FSM 能走完整流程(写16权重→喂16数据→排水→done),
//      并在有输出时正确计数。
//
// 说明:真正的"喂真 RTL 看输出"预仿真需在 Vivado/Questa 做(前端 RTL 的
//      隐式线网/后置声明风格,iverilog 无法整层级 elabora)。为在 iverilog 里
//      也能自检,这里用一个【占位芯片模型 chip_standin】扮演 DUT:
//      - 它按 top_module 的裸接口工作;
//      - 收到 16 个"非空闲数据写"后,开始连发若干 valid 结果(模拟出结果)。
//      - ⚠ 占位模型**不是 gemmu**,只用于验证测试平台驱动/计数/状态机,
//        不验证 gemmu 数值。DUT rst 高有效,故接 tester 时反相。
// ============================================================================
`timescale 1ns/1ps
`default_nettype none

module tb_chip_test_top;

    logic sys_clk = 1'b0;
    always #10 sys_clk = ~sys_clk;          // 50 MHz

    logic sys_rst_n;
    logic [3:0] led;
    logic uart_tx;

    logic        chip_clk_o, chip_rst_o, chip_inst_o;
    logic [1:0]  chip_id_o;
    logic [7:0]  chip_data_o;
    logic [17:0] chip_result_i;
    logic        chip_valid_i;
    logic [1:0]  chip_id_ret_i;

    // 被测测试平台(分频调小加速)
    chip_test_top #(.DUT_CLK_DIV(2)) uut (
        .sys_clk      (sys_clk),
        .sys_rst_n    (sys_rst_n),
        .uart_tx      (uart_tx),
        .led          (led),
        .chip_clk_o   (chip_clk_o),
        .chip_rst_o   (chip_rst_o),
        .chip_inst_o  (chip_inst_o),
        .chip_id_o    (chip_id_o),
        .chip_data_o  (chip_data_o),
        .chip_result_i(chip_result_i),
        .chip_valid_i (chip_valid_i),
        .chip_id_ret_i(chip_id_ret_i)
    );

    // ---- 占位芯片模型(仅 harness 自检,非 gemmu) ----
    logic dut_rst;
    assign dut_rst = ~chip_rst_o;

    chip_standin u_standin (
        .clk     (chip_clk_o),
        .rst     (dut_rst),
        .id_i    (chip_id_o),
        .inst_i  (chip_inst_o),
        .data_i  (chip_data_o),
        .result_o(chip_result_i),
        .valid_o (chip_valid_i),
        .id_o    (chip_id_ret_i)
    );

    // ---- 监控 ----
    integer valid_edges = 0;

    initial begin
        sys_rst_n = 1'b0;
        repeat(20) @(posedge sys_clk);
        sys_rst_n = 1'b1;                    // 释放板级复位

        forever @(posedge sys_clk) begin
            if (chip_valid_i)
                valid_edges = valid_edges + 1;
            if (uut.ctrl_done) begin
                $display("[%0t] DONE: valid_edges=%0d  result_count=%0d  busy=%b",
                         $time, valid_edges, uut.ctrl_result_count, uut.ctrl_busy);
                $display("[%0t] led=%b  (led[0]心跳 led[1]曾出结果 led[2]完成 led[3]超时)", $time, led);
                $display("[%0t] monitor: had_valid=%b out_sane=%b   report_pass=%b",
                         $time, uut.mon_had_valid, uut.mon_out_sane, uut.sane_sync);
                $finish;
            end
        end
    end

    initial $dumpfile("out/tb_chip_test_top.vcd");
    initial $dumpvars(0, tb_chip_test_top);

endmodule

// ----------------------------------------------------------------------------
// chip_standin —— 行为级占位芯片(仅供 harness 自检)
// 收到 16 次"非空闲数据写"(inst=0 && id!=0)后,随后每个周期连发 16 个
// valid 结果(result 递增值),让测试平台能数到输出并走到 done。
// ----------------------------------------------------------------------------
`default_nettype none
module chip_standin (
    input  wire logic        clk,
    input  wire logic        rst,            // 高有效
    input  wire logic [1:0]  id_i,
    input  wire logic        inst_i,
    input  wire logic [7:0]  data_i,
    output      logic [17:0] result_o,
    output      logic        valid_o,
    output      logic [1:0]  id_o
);
    logic [4:0] data_write_cnt;   // 数数据写(0..16)
    logic       produce;          // 数据喂满后开始出结果
    logic [4:0] out_cnt;
    logic [1:0] last_id;          // 记录喂入时用的任务 id(更贴近真实芯片语义)

    always_ff @(posedge clk) begin
        if (rst) begin
            data_write_cnt <= '0;
            produce        <= 1'b0;
            out_cnt        <= '0;
            last_id        <= 2'b00;
            valid_o        <= 1'b0;
            result_o       <= '0;
            id_o           <= 2'b00;
        end else begin
            valid_o <= 1'b0;                 // 默认不输出

            // 计数"非空闲数据写",并记住任务 id
            if (!inst_i && (id_i != 2'b00)) begin
                last_id <= id_i;
                if (data_write_cnt == 5'd15)
                    produce <= 1'b1;         // 喂满即开始出结果
                else
                    data_write_cnt <= data_write_cnt + 1'b1;
            end

            // 连发 16 个结果(在 tester 的 DRAIN 窗口内,可被数到)
            if (produce && (out_cnt < 5'd16)) begin
                valid_o  <= 1'b1;
                result_o <= {14'b0, out_cnt[3:0]};
                id_o     <= last_id;         // 沿用喂入时的任务 id
                out_cnt  <= out_cnt + 1'b1;
            end else if (out_cnt >= 5'd16) begin
                produce  <= 1'b0;            // 发完停止
            end
        end
    end
endmodule
`default_nettype wire
