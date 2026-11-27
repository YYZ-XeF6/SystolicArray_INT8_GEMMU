// ============================================================================
// uart_tx —— 纯 PL 的 UART 发送器(8N1,1 起始位 + 8 数据位 LSB-first + 1 停止位)
// ============================================================================
// 用途:结果/状态上报,不需要 PS。空闲时 TX 拉高。
//
// 用法:
//   - 空闲(tx_busy_o==0)时,把一字节放到 tx_byte_i 并打一拍 tx_strobe_i,
//     模块会自动发完 1 起始 + 8 数据 + 1 停止;期间 tx_busy_o 拉高。
//   - 下一条要等 tx_busy_o 拉低后再 strobe。
//
// 时钟:建议用板级高频时钟(such as sys_clk 50MHz),使 波特率分频更准。
// ============================================================================
`default_nettype none

module uart_tx #(
    parameter integer CLK_HZ = 50_000_000,   // 工作时钟频率(Hz)
    parameter integer BAUD   = 115200        // 波特率
)(
    input  wire logic clk,
    input  wire logic rst_n,                 // 低有效复位
    input  wire logic [7:0] tx_byte_i,       // 待发字节
    input  wire logic       tx_strobe_i,     // 单拍加载请求(需在空闲时给)
    output      logic       tx_busy_o,       // 1 = 正在发送
    output      logic       tx_o             // 串行输出(idle=高)
);

    // 波特率分频:每个 clk 周期累加,满 DIV 次产生 1 个 baud_tick
    localparam integer DIV  = CLK_HZ / BAUD;
    localparam integer DIVW = (DIV > 1) ? $clog2(DIV) : 1;

    logic [DIVW-1:0] baud_cnt;
    wire             baud_tick = (baud_cnt == DIV[DIVW-1:0] - 1);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            baud_cnt <= '0;
        else
            baud_cnt <= baud_tick ? '0 : baud_cnt + 1'b1;
    end

    // 发送状态:bit_pos = 0(start),1..8(data LSB-first),9(stop)
    logic       tx_busy;
    logic [3:0] bit_pos;
    logic [7:0] shreg;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx_busy <= 1'b0;
            bit_pos <= 4'd0;
            shreg   <= 8'd0;
        end else if (!tx_busy && tx_strobe_i) begin
            tx_busy <= 1'b1;      // 装入并进入起始位时段
            bit_pos <= 4'd0;
            shreg   <= tx_byte_i;
        end else if (tx_busy && baud_tick) begin
            if (bit_pos == 4'd9) begin   // 停止位时段结束
                tx_busy <= 1'b0;
                bit_pos <= 4'd0;
            end else begin
                bit_pos <= bit_pos + 1'b1;
            end
        end
    end

    // 组合确定当前要输出的电平
    logic tx_level;
    always_comb begin
        if (!tx_busy) begin
            tx_level = 1'b1;                     // 空闲高
        end else begin
            case (bit_pos)
                4'd0:    tx_level = 1'b0;                         // start
                4'd9:    tx_level = 1'b1;                         // stop
                default: tx_level = shreg[bit_pos - 1'b1];        // data,LSB first
            endcase
        end
    end

    assign tx_o      = tx_level;
    assign tx_busy_o = tx_busy;

endmodule
`default_nettype wire
