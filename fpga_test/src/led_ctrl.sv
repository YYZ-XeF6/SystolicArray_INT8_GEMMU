// ============================================================================
// led_ctrl —— 板载 LED 状态灯(dut_clk 域)
// ============================================================================
// LED[3:0] 映射(bring-up 期):
//   led[0] 心跳:以 BLINK_LIMIT 为周期翻转,证明时钟活着
//   led[1] 曾出结果: had_valid(见到过一次芯片 valid)
//   led[2] 本次完成: done
//   led[3] 异常超时: timeout
//
// 说明:心跳若直接以 dut_clk 翻转会太快看不清,故用计数器分到人眼可见频率。
// ============================================================================
`default_nettype none

module led_ctrl #(
    parameter integer BLINK_LIMIT = 24_000_000   // 心跳翻转周期(约 0.5s@50MHz)
)(
    input  wire logic clk,          // dut_clk
    input  wire logic rst_n,        // 低有效复位

    input  wire logic done_i,       // 测试完成
    input  wire logic timeout_i,    // 超时异常
    input  wire logic had_valid_i,  // 出现过有效结果

    output      logic [3:0] led_o   // 板载 LED
);

    logic [23:0] blink_cnt;
    logic        beat;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            blink_cnt <= '0;
            beat      <= 1'b0;
        end else begin
            if (blink_cnt == BLINK_LIMIT[23:0] - 1) begin
                blink_cnt <= '0;
                beat      <= ~beat;
            end else begin
                blink_cnt <= blink_cnt + 1'b1;
            end
        end
    end

    assign led_o[0] = beat;
    assign led_o[1] = had_valid_i;
    assign led_o[2] = done_i;
    assign led_o[3] = timeout_i;

endmodule
`default_nettype wire
