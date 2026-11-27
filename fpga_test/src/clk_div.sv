// clk_div: 简单整数分频器
// 输入 50MHz 板载时钟,输出 clk = clk_in / DIV 的低频时钟。
// 用于先把芯片时钟调低做 bring-up(如 50MHz/4 = 12.5MHz 起步)。
//
// 注意:
//  - 本模块用寄存器翻转产生分频时钟,是"分频后当独立时钟"的最简做法。
//  - 若要更规范,更推荐"整数分频到 clk / 每 N 拍给一个 clock-enable",
//    或用 MMCM/PLL + BUFG。是否加 BUFG / 走专用时钟资源,待上板约束时定。
`default_nettype none

module clk_div #(
    parameter integer DIV = 4          // 分频比(建议偶数,>=2)
)(
    input  wire logic clk_in,
    input  wire logic rst_n,           // 低有效复位
    output      logic clk_out
);
    // 保证 DIV 是正整数(防止 $clog2 对 0/1 出问题)
    localparam integer DIV_SAFE = (DIV < 2) ? 2 : DIV;
    localparam integer CNT_TOP   = (DIV_SAFE >> 1) - 1;   // 半个周期计数上限
    localparam integer CW        = (DIV_SAFE > 1) ? $clog2(DIV_SAFE) : 1;

    logic [CW-1:0] cnt;
    logic          clk_q;

    always_ff @(posedge clk_in or negedge rst_n) begin
        if (!rst_n) begin
            cnt   <= '0;
            clk_q <= 1'b0;
        end else begin
            if (cnt == CNT_TOP[CW-1:0]) begin
                cnt   <= '0;
                clk_q <= ~clk_q;
            end else begin
                cnt <= cnt + 1'b1;
            end
        end
    end

    assign clk_out = clk_q;

endmodule
`default_nettype wire
