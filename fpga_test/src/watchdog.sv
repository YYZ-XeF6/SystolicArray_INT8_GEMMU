// ============================================================================
// watchdog —— 超时看门狗(dut_clk 域)
// ============================================================================
// 职责:若"一次测试/一个阶段"在 run_i 持续期间、超过 LIMIT_CYCLES 仍未完成
//      (未收到 clear_i),则判为异常,拉高 timeout_o 并锁存(异常复位条件)。
//
// 用法:
//   - run_i   = 1:本阶段在等待完成,开始计时;
//   - clear_i = 1:阶段正常完成 → 清零、不触发超时;
//   - 一旦超时,timeout_o 锁存为 1,直到复位。
//
// 在 bring-up 阶段,控制器本身有有限的 DRAIN 窗口、总能走到 done,
// 所以此看门狗更多是"安全兜底";待加入 golden 比对后,它可用于检测
// "该出结果却没出够/芯片卡死"的场合。
// ============================================================================
`default_nettype none

module watchdog #(
    parameter integer LIMIT_CYCLES = 4_000_000   // 超时上限(周期)
)(
    input  wire logic clk,          // dut_clk
    input  wire logic rst_n,        // 低有效复位(dut_clk 域)

    input  wire logic run_i,        // 1 = 本阶段进行中,需要看门
    input  wire logic clear_i,      // 1 = 阶段正常完成,清零

    output      logic timeout_o     // 1 = 超时异常(锁存)
);

    logic [31:0] cnt;
    logic        timed_out;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt       <= '0;
            timed_out <= 1'b0;
        end else if (clear_i) begin
            cnt       <= '0;            // 正常完成,复位看门
            timed_out <= 1'b0;
        end else if (run_i && !timed_out) begin
            if (cnt == LIMIT_CYCLES[31:0] - 1)
                timed_out <= 1'b1;      // 超时
            else
                cnt <= cnt + 1'b1;
        end
    end

    assign timeout_o = timed_out;

endmodule
`default_nettype wire
