// ============================================================================
// chip_test_ctrl —— 芯片测试控制器(顶层状态机)【最简 v1】
// ============================================================================
// 目标:先做"最简链路验证"——复位释放后,自动执行一段固定激励:
//     写满 16 权重 → 喂 16 数据(单任务 id) → 停喂等待/统计芯片输出。
// 用途:先确认"激励灌得进真片、真片能吐出 valid_o"这条通路,暂不判数值。
//
// 说明:
//  - 权重/数据目前是模块内写死的占位 ROM(便于无文件即可跑通)。
//    下一步按约定改成"COE 事件流回放"(见 CHIP_TEST_DESIGN §3/§5)。
//  - 单时钟域(clk = dut_clk),复位 rst_n 低有效、已同步(见顶层)。
// ============================================================================
`default_nettype none

module chip_test_ctrl #(
    parameter integer TASK_ID     = 2'd1,  // 本次喂数据的任务 id (01)
    parameter integer WEIGHT_NUM  = 16,    // 权重个数
    parameter integer DATA_NUM    = 16,    // 单任务数据个数
    parameter integer DRAIN_WINDOW= 2000   // 等结果窗口(周期);超窗仍未收齐则 stop
)(
    // ---------------- 时钟/复位 ----------------
    input  wire logic clk,        // dut_clk
    input  wire logic rst_n,      // 低有效复位(dut_clk 域)

    // ---------------- 来自芯片 ----------------
    // 注:bring-up 阶段只需"是否出现结果",故只取 valid;
    //     任务 id 的比对留给后续 scoreboard(其自身会接 chip_id_ret_i)。
    input  wire logic        chip_valid_i,   // <- valid_o

    // ---------------- 到芯片(驱动) ----------------
    output      logic        chip_inst_o,    // -> inst_i
    output      logic [1:0]  chip_id_o,      // -> id_i
    output      logic [7:0]  chip_data_o,    // -> data_i

    // ---------------- 状态/结果 ----------------
    output      logic        busy,           // 1 = 测试进行中
    output      logic        done,           // 1 = 本次测试结束
    output      logic [31:0] result_count    // 窗口内数到的有效结果数
);

    // ---- 状态编码 ----
    typedef enum logic [2:0] {
        S_IDLE        = 3'd0,   // 等待(复位释放后自动开始)
        S_WEIGHT_LOAD = 3'd1,   // 写 16 权重
        S_DATA_FEED   = 3'd2,   // 喂 16 数据(单任务)
        S_DRAIN       = 3'd3,   // 停喂,等芯片把结果吐完
        S_DONE        = 3'd4    // 结束
    } state_t;

    state_t st;
    logic [7:0] wcnt;            // 权重写指针 (0..15)
    logic [7:0] dcnt;            // 数据喂指针 (0..15)
    logic [15:0] drain_cnt;      // 排水/等待窗口计数
    logic [31:0] res_cnt;        // 数到的有效结果

    // ---- 占位权重/数据生成(公式化,仅为最小链路;正确性后续 COE 阶段才验) ----
    // 权重: 单位阵 identity → 元素 = (行 == 列)? 1 : 0   (row-major: 行=idx[3:2], 列=idx[1:0])
    function automatic logic [7:0] weight_byte(input logic [7:0] idx);
        weight_byte = (idx[3:2] == idx[1:0]) ? 8'h01 : 8'h00;
    endfunction
    // 数据: 简单递增值 1..16(仅触发计算)
    function automatic logic [7:0] data_byte(input logic [7:0] idx);
        data_byte = idx + 8'd1;
    endfunction

    // =====================================================================
    // 状态转移
    // =====================================================================
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            st         <= S_IDLE;
            wcnt       <= '0;
            dcnt       <= '0;
            drain_cnt  <= '0;
            res_cnt    <= '0;
        end else begin
            case (st)
                S_IDLE:        st <= S_WEIGHT_LOAD;              // 复位后自动开跑

                S_WEIGHT_LOAD: begin
                    if (wcnt == WEIGHT_NUM[7:0]-1) begin
                        wcnt <= '0;
                        st   <= S_DATA_FEED;
                    end else begin
                        wcnt <= wcnt + 1'b1;
                    end
                end

                S_DATA_FEED: begin
                    if (dcnt == DATA_NUM[7:0]-1) begin
                        dcnt <= '0;
                        st   <= S_DRAIN;
                    end else begin
                        dcnt <= dcnt + 1'b1;
                    end
                end

                S_DRAIN: begin
                    if (chip_valid_i)
                        res_cnt <= res_cnt + 1'b1;                // 数有效结果
                    if (drain_cnt == DRAIN_WINDOW[15:0]-1)
                        st <= S_DONE;                             // 超窗结束
                    else
                        drain_cnt <= drain_cnt + 1'b1;
                end

                default: st <= S_DONE;
            endcase
        end
    end

    // =====================================================================
    // 组合输出
    // =====================================================================
    always_comb begin
        // 缺省: 空闲(idle)
        chip_inst_o = 1'b0;
        chip_id_o   = 2'b00;
        chip_data_o = 8'h00;

        case (st)
            S_WEIGHT_LOAD: begin
                chip_inst_o = 1'b1;                                // 写权重
                chip_id_o   = 2'b00;                               // 权重阶段 id 无关
                chip_data_o = weight_byte(wcnt);
            end
            S_DATA_FEED: begin
                chip_inst_o = 1'b0;                                // 喂数据
                chip_id_o   = TASK_ID[1:0];
                chip_data_o = data_byte(dcnt);
            end
            default: ;                                             // 其余状态保持空闲
        endcase
    end

    assign busy = (st == S_WEIGHT_LOAD) || (st == S_DATA_FEED) || (st == S_DRAIN);
    assign done = (st == S_DONE);
    assign result_count = res_cnt;

endmodule
`default_nettype wire
