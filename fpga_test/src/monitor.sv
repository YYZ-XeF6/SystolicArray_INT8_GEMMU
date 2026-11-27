// ============================================================================
// monitor —— 芯片输出采样/健康检查(dut_clk 域)
// ============================================================================
// 职责:
//   - 观察真芯片回来的 result_o / valid_o / id_o;
//   - 输出两个"粘滞(锁存)"标志,供 LED 与串口判定使用:
//       had_valid_o : 曾出现过至少一次 valid_o(=1 后保持)
//       out_sane_o  : 曾出现过一次"看起来正常"的结果 —— 该拍 valid_o=1,
//                     且 result_o != 0、id_o != 0(=1 后保持)
//
// 说明:
//   - 这些判断会让 chip_result_i / chip_id_ret_i 的**每一位都被真实使用**
//     (比较会展开成按位归约),因此不会出现 "port has no load" 的综合提示;
//   - had_valid_o 用于 LED(曾出结果);out_sane_o 用于串口 PASS 判定,
//     让 PASS 从"有 valid"提升为"有 valid 且 result/id 都非零";
//   - 逻辑在 dut_clk 域,复位与其它 dut 域模块一致。
// ============================================================================
`default_nettype none

module monitor (
    input  wire logic        clk,           // dut_clk
    input  wire logic        rst_n,         // 低有效复位(dut_clk 域)

    // ---- 来自芯片引脚 ----
    input  wire logic [17:0] chip_result_i,  // <- result_o
    input  wire logic        chip_valid_i,   // <- valid_o
    input  wire logic [1:0]  chip_id_ret_i,  // <- id_o

    // ---- 状态(粘滞标志,复位后清零) ----
    output      logic        had_valid_o,    // 曾出现有效结果
    output      logic        out_sane_o      // 曾出现"有效且 result/id 均非零"的结果
);

    logic had_valid_q;
    logic out_sane_q;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            had_valid_q <= 1'b0;
            out_sane_q   <= 1'b0;
        end else if (chip_valid_i) begin
            had_valid_q <= 1'b1;
            // 该拍结果"有效且 result 非零、id 非零" → 锁存 sanity 标志
            if ((chip_result_i != 18'd0) && (chip_id_ret_i != 2'd0))
                out_sane_q <= 1'b1;
        end
    end

    assign had_valid_o = had_valid_q;
    assign out_sane_o  = out_sane_q;

endmodule
`default_nettype wire
