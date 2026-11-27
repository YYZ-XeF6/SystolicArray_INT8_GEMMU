// ============================================================================
// io_test_stim —— IO/连接性测试激励(dut_clk 域)
// ============================================================================
// 目的:给芯片输入喂一组"人眼/波形一眼能认出、且永不停歇"的图案,
//      用于在 FPGA 上(ILA/示波器)确认 ZYNQ↔芯片引脚的物理连接与分配是否正确。
//
// 特征(时序相对间隔,便于从波形上分辨每一根线):
//   - chip_data_o = 自由计数器低 8 位 → 每拍 +1(0..255 循环,最活跃)
//   - chip_id_o   = 计数器 bit[9:8]  → 每 256 拍步进一次(0..3 循环,较缓)
//   - chip_inst_o = 计数器 bit[10]    → 每 1024 拍翻转一次(最慢,方波)
// 计数器自由运行、永不停止 → 不会因"输入持续/超时"而停住或中断输出观察。
//
// 注意:这是【纯观察连线】用,不验证 gemmu 数值。喂入并非按协议的一整组
//      权重/数据,芯片内部会做任意工作,但对"看引脚是否翻转"无影响。
//      若只想看"出方向(ZYNQ→芯片)"引脚,本模块已足够;想看芯片正常回
//      valid,则改用 bring-up 模式(时序完整)喂最小序列。
// ============================================================================
`default_nettype none

module io_test_stim (
    input  wire logic clk,          // dut_clk
    input  wire logic rst_n,        // 低有效复位

    output      logic        inst_o,    // -> inst_i
    output      logic [1:0]  id_o,      // -> id_i
    output      logic [7:0]  data_o     // -> data_i
);

    // 自由运行的计数器(连续,不被任何握手/超时打断)
    logic [15:0] cnt;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            cnt <= '0;
        else
            cnt <= cnt + 1'b1;
    end

    // 由计数器各段派生出间隔不同的图案
    assign data_o = cnt[7:0];        // 每拍递变
    assign id_o   = cnt[9:8];        // 每 256 拍进一次
    assign inst_o = cnt[10];         // 每 1024 拍翻转一次

endmodule
`default_nettype wire
