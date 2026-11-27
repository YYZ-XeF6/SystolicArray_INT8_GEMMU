// ============================================================================
// chip_test_top —— FPGA(ZYNQ-7020 PL)侧"真芯片级测试"顶层(bring-up v7)
// ============================================================================
// 被测对象:gemmu 真芯片(已流片回板),接口即 src/top_module.sv 的裸接口。
//
//   端口命名
//   ---------------------------------------------------------
//   sys_*           板级信号(复位低有效,_n 后缀)
//   *_o / *_i       到芯片驱动 / 来自芯片采样
//   chip_*_o         高/低: chip_clk_o 直接输出; chip_rst_o 为【低有效】
//   ---------------------------------------------------------
//   DUT top_module(芯片)   <==>   本顶层
//   clk   (芯片时钟)      <==    chip_clk_o   (分频后喂芯片)
//   rst   (芯片复位)      <==    chip_rst_o   (低有效: 0=复位)
//   inst_i                <==    chip_inst_o
//   id_i                  <==    chip_id_o
//   data_i                <==    chip_data_o
//   result_o/valid_o/id_o ==>    chip_result_i / chip_valid_i / chip_id_ret_i
//
//   ⚠ chip_rst_o 低有效 ≠ src/top_module.sv 里 RTL 的 rst 高有效;
//     以后 P0 预仿真把 RTL 当 DUT 时需对 RST 反相。
//
//   结构说明(v7:单一路径)
//   - 本版本**去掉了 MODE_SEL / IO 模式**,只保留 bring-up 一条路径:
//     复位释放 → 写16权重 → 喂16数据 → DRAIN 等结果 → DONE(然后停住)。
//   - 顶层输出口由各子模块实例的**输出端口直接驱动**(不再经过 generate 里的
//     中间变量),避免 Vivado Linter 对"generate 内实例驱动"误判为未赋值。
//   - 若日后仍需"纯看连线"的图案激励,可单独做一份工程/bitstream;
//     `io_test_stim.sv` 仍保留在目录里备用(当前不实例化)。
//
//   时钟域
//   - 控制/芯片路径: dut_clk = sys_clk / DUT_CLK_DIV;
//   - 串口上报: sys_clk,保证 115200 分频准;
//   - 两域交界仅"测试结束后的稳定状态/数值",2FF 同步 + 一次快照。
// ============================================================================
`default_nettype none

module chip_test_top #(
    parameter integer CLKIN_HZ    = 50_000_000,   // 板载晶振(Hz)
    parameter integer DUT_CLK_DIV = 50,           // 芯片时钟分频比
    parameter integer UART_BAUD   = 115200,       // 串口波特率
    parameter integer BLINK_LIMIT = 24_000_000,   // LED 心跳周期(@sys_clk 计)
    parameter integer WD_LIMIT    = 4_000_000     // 看门狗上限(dut_clk 计)
)(
    // ---------------- 板级 I/O ----------------
    input  wire logic sys_clk,        // 板载晶振 50MHz
    input  wire logic sys_rst_n,      // 复位按钮(低有效,按下=0)
    output      logic uart_tx,        // 结果串口 TX(纯 PL)
    output      logic [3:0] led,      // [0]=心跳 [1]=曾出结果 [2]=完成 [3]=超时

    // ---------------- 到真芯片 ----------------
    output      logic chip_clk_o,     // 芯片时钟
    output      logic chip_rst_o,     // 芯片复位(低有效: 0=复位)
    output      logic chip_inst_o,    // -> inst_i
    output      logic [1:0] chip_id_o,// -> id_i
    output      logic [7:0] chip_data_o, // -> data_i

    // ---------------- 来自真芯片 ----------------
    input  wire logic [17:0] chip_result_i,   // <- result_o
    input  wire logic        chip_valid_i,    // <- valid_o
    input  wire logic [1:0]  chip_id_ret_i    // <- id_o
);

    // =====================================================================
    // 1) dut_clk 分频(复位用原始 sys_rst_n,保证先起跑、无死锁)
    // =====================================================================
    logic dut_clk;
    clk_div #(.DIV(DUT_CLK_DIV)) u_clk_div (
        .clk_in (sys_clk),
        .rst_n  (sys_rst_n),
        .clk_out(dut_clk)
    );
    assign chip_clk_o = dut_clk;

    // =====================================================================
    // 2) dut_clk 域复位(异步置位/同步释放,低有效)
    // =====================================================================
    logic dut_rst_n_ff1;
    logic dut_rst_n;
    always_ff @(posedge dut_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            dut_rst_n_ff1 <= 1'b0;
            dut_rst_n     <= 1'b0;
        end else begin
            dut_rst_n_ff1 <= 1'b1;
            dut_rst_n     <= dut_rst_n_ff1;
        end
    end
    assign chip_rst_o = dut_rst_n;         // 低有效,复位释放即放行芯片

    // =====================================================================
    // 3) dut 域: 控制器 + 输出采样 + 看门狗 + LED
    // =====================================================================
    logic ctrl_busy, ctrl_done;
    logic [31:0] ctrl_result_count;
    logic mon_had_valid;
    logic wd_timeout;

    // 3a) 测试控制器(状态机: 写16权重→喂16数据→排水→done)
    chip_test_ctrl #(
        .TASK_ID      (2'd1),
        .WEIGHT_NUM   (16),
        .DATA_NUM     (16),
        .DRAIN_WINDOW (2000)
    ) u_ctrl (
        .clk          (dut_clk),
        .rst_n        (dut_rst_n),
        .chip_valid_i (chip_valid_i),
        .chip_inst_o  (chip_inst_o),     // 直接驱动顶层输出口
        .chip_id_o    (chip_id_o),
        .chip_data_o  (chip_data_o),
        .busy         (ctrl_busy),
        .done         (ctrl_done),
        .result_count (ctrl_result_count)
    );

    // 3b) 输出观察/健康检查(用掉芯片回来的 result/id/valid 每一位)
    logic mon_out_sane;
    monitor u_monitor (
        .clk          (dut_clk),
        .rst_n        (dut_rst_n),
        .chip_result_i(chip_result_i),
        .chip_valid_i (chip_valid_i),
        .chip_id_ret_i(chip_id_ret_i),
        .had_valid_o  (mon_had_valid),
        .out_sane_o   (mon_out_sane)
    );

    // 3c) 看门狗:仅在"测试进行中(busy)"时计时,超时即异常
    watchdog #(.LIMIT_CYCLES(WD_LIMIT)) u_watchdog (
        .clk      (dut_clk),
        .rst_n    (dut_rst_n),
        .run_i    (ctrl_busy),
        .clear_i  (ctrl_done),
        .timeout_o(wd_timeout)
    );

    // 3d) LED: 心跳 / 曾出结果 / 完成 / 超时
    led_ctrl #(.BLINK_LIMIT(BLINK_LIMIT)) u_led (
        .clk        (dut_clk),
        .rst_n      (dut_rst_n),
        .done_i     (ctrl_done),
        .timeout_i  (wd_timeout),
        .had_valid_i(mon_had_valid),
        .led_o      (led)                // 直接驱动顶层输出口
    );

    // =====================================================================
    // 4) sys 域: 复位同步 + 结果串口上报
    // =====================================================================
    logic sys_rst_n_ff1, sys_rst_n_sync;
    always_ff @(posedge sys_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            sys_rst_n_ff1 <= 1'b0;
            sys_rst_n_sync<= 1'b0;
        end else begin
            sys_rst_n_ff1 <= 1'b1;
            sys_rst_n_sync<= sys_rst_n_ff1;
        end
    end

    // 把 dut 域的 done / timeout / sanity 同步到 sys 域
    logic done_d1, done_sync;
    logic wd_d1,   wd_sync;
    logic sane_d1, sane_sync;
    always_ff @(posedge sys_clk) begin
        done_d1   <= ctrl_done;
        done_sync <= done_d1;
        wd_d1     <= wd_timeout;
        wd_sync   <= wd_d1;
        sane_d1   <= mon_out_sane;
        sane_sync <= sane_d1;
    end
    wire done_rise = done_sync && !done_d1;      // ctrl_done 上升沿(sys 域)

    // 测试结束后快照结果数(dut 值在 done 后已稳定,故单次采样即可)
    logic [31:0] report_count;
    logic        report_pass;
    logic        report_go;
    always_ff @(posedge sys_clk) begin
        if (!sys_rst_n_sync) begin
            report_count <= '0;
            report_pass  <= 1'b0;
            report_go    <= 1'b0;
        end else if (done_rise) begin
            report_count <= ctrl_result_count;   // 稳定后采样
            report_pass  <= ~wd_sync & sane_sync; // 无超时 且 出现过 sane 结果
            report_go    <= 1'b1;                // 触发一次上报
        end else begin
            report_go    <= 1'b0;                // 单拍
        end
    end

    // 串口打印:消息 = \r\n + 8位hex(res) + P/F + \r\n
    uart_report #(.CLK_HZ(CLKIN_HZ), .BAUD(UART_BAUD)) u_report (
        .clk      (sys_clk),
        .rst_n    (sys_rst_n_sync),
        .start_i  (report_go),
        .res_val_i(report_count),
        .pass_i   (report_pass),
        .tx_o     (uart_tx)              // 直接驱动顶层输出口
    );

endmodule
`default_nettype wire
