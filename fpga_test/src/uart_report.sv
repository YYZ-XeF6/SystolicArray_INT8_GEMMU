// ============================================================================
// uart_report —— 结果串口打印(纯 PL,sys_clk 域)
// ============================================================================
// 职责:收到 start_i 后,把一段 ASCII 通过 uart_tx 发出。消息固定 13 字节:
//       CR LF + 8 位十六进制(res_val) + 判据字符('P'=通过 / 'F'=失败) + CR LF
//       例如: \r\n0000000AP\r\n   (res=0xA, PASS)
//
// 说明:
//   - 本模块跑在 sys_clk(高频),保证 115200 分频准确;
//   - res_val_i 通常来自 dut 域,在"测试已结束、数值稳定"后快照一次再传入,
//     因此这里不再做逐位同步(注释见顶层)。
// ============================================================================
`default_nettype none

module uart_report #(
    parameter integer CLK_HZ = 50_000_000,
    parameter integer BAUD   = 115200
)(
    input  wire logic clk,           // sys_clk
    input  wire logic rst_n,         // 低有效复位(sys_clk 域)

    input  wire logic        start_i,   // 单拍:开始打印
    input  wire logic [31:0] res_val_i, // 要打印的结果值(稳定后给)
    input  wire logic        pass_i,    // 判据字符: 1=P / 0=F

    output      logic tx_o             // 串行输出
);

    // ---- 十六进制/ASCII 辅助 ----
    function automatic logic [3:0] nibble_of(input logic [31:0] v,
                                             input logic [3:0]  n);
        nibble_of = v[n*4 +: 4];          // n=0 → bits[3:0](LSB)
    endfunction
    function automatic logic [7:0] ascii_hex(input logic [3:0] nib);
        ascii_hex = (nib < 4'd10) ? (8'h30 + {4'b0, nib})      // '0'..'9'
                                  : (8'h37 + {4'b0, nib});     // 'A'..'F'
    endfunction

    // ---- uart_tx 实例 ----
    logic uart_busy;
    logic uart_strobe;
    logic [7:0] cur_byte;

    uart_tx #(.CLK_HZ(CLK_HZ), .BAUD(BAUD)) u_uart (
        .clk          (clk),
        .rst_n        (rst_n),
        .tx_byte_i    (cur_byte),
        .tx_strobe_i  (uart_strobe),
        .tx_busy_o    (uart_busy),
        .tx_o         (tx_o)
    );

    // ---- 发送状态机 ----
    localparam logic [1:0] S_IDLE = 2'd0, S_RUN = 2'd1, S_DONE = 2'd2;
    logic [1:0] st;
    logic [3:0] idx;                 // 0..12 消息内位置
    logic       busy_prev;           // 上一拍 uart_busy(检测“发完一个字节”的下降沿)

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            st        <= S_IDLE;
            idx       <= '0;
            busy_prev <= 1'b1;
        end else begin
            busy_prev <= uart_busy;
            case (st)
                S_IDLE: begin
                    if (start_i) begin
                        st  <= S_RUN;
                        idx <= '0;
                    end
                end
                S_RUN: begin
                    // uart_busy 下降沿 → 上一个字节已发完
                    if (busy_prev && !uart_busy) begin
                        if (idx == 4'd12)
                            st <= S_DONE;
                        else
                            idx <= idx + 1'b1;
                    end
                end
                default: st <= S_DONE;    // 打印完成,等下次复位/触发
            endcase
        end
    end

    // 空闲时对 uart 拉 strobe,呈上当前字节
    assign uart_strobe = (st == S_RUN) ? ~uart_busy : 1'b0;

    // ---- 组合生成当前消息字节 ----
    always_comb begin
        cur_byte = 8'h00;
        case (idx)
            4'd0:  cur_byte = 8'h0D;                       // \r
            4'd1:  cur_byte = 8'h0A;                       // \n
            4'd10: cur_byte = pass_i ? 8'h50 : 8'h46;      // 'P' / 'F'
            4'd11: cur_byte = 8'h0D;                       // \r
            4'd12: cur_byte = 8'h0A;                       // \n
            default: begin                                  // idx 2..9 → 8 位 hex(MSB 在前)
                // 高位在前: idx=2 取 MSB nibble(bits[31:28]), idx=9 取 LSB(bits[3:0])
                cur_byte = ascii_hex(nibble_of(res_val_i, 4'd9 - idx[3:0]));
            end
        endcase
    end

endmodule
`default_nettype wire
