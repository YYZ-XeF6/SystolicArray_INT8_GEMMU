`include "defines.sv"

module pe (
    input                                       clk,
    input                                       rst,

    // every 4 cycles valid
    input                                       valid_i,

    // every 4 cycles data and weight update
    input       [`DATA_WIDTH-1:0]               a_i,
    input       [`DATA_WIDTH-1:0]               b_i,

    output      [`DATA_WIDTH-1:0]               a_o,
    output      [`DATA_WIDTH-1:0]               b_o,
    output      [`OUTPUT_WIDTH-1:0]             result_o
);
    
    reg [`DATA_WIDTH-1:0] a_reg;
    reg [`DATA_WIDTH-1:0] b_reg;
    reg [`OUTPUT_WIDTH-1:0] partial_sum;
    
    always_ff @(posedge clk) begin
        if (rst) begin
            a_reg <= `DATA_WIDTH'b0;
            b_reg <= `DATA_WIDTH'b0;
        end
        else if (valid_i) begin
            a_reg <= a_i;
            b_reg <= b_i;
        end
        else begin
            a_reg <= a_reg;
            b_reg <= b_reg;
        end
    end

    // TODO: 4-cycle MAC


    logic   done          // 完成标志，高电平一个周期
    logic [1:0]         cnt;                // 周期计数器 (0~3)
    logic signed [17:0] mul_partial_sum;                 // 部分积

    // Booth 编码选择信号
    logic [2:0] booth;

    always_ff@(posedge clk) begin
            unique case (cnt)
                2'd0: booth = {b_reg[7], b_reg[6], b_reg[5]};
                2'd1: booth = {b_reg[5], b_reg[4], b_reg[3]};
                2'd2: booth = {b_reg[3], b_reg[2], b_reg[1]};
                2'd3: booth = {b_reg[1], b_reg[0], 1'b0};
                default: booth = 3'b000;
            endcase

            // 部分积生成（基4 Booth）
            unique case (booth)
                3'b000, 3'b111: mul_partial_sum = 18'sd0;                                        // 0
                3'b001, 3'b010: mul_partial_sum = { {10{a_reg[7]}}, a_reg };                     // +a
                3'b011:         mul_partial_sum = { {9{a_reg[7]}}, a_reg, 1'b0 };                // +2a
                3'b100:         mul_partial_sum = - { {9{a_reg[7]}}, a_reg, 1'b0 };              // -2a
                3'b101, 3'b110: mul_partial_sum = - { {10{a_reg[7]}}, a_reg };                   // -a
                default: mul_partial_sum = 18'sd0;
            endcase
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            cnt    <= 2'b00;
            partial_sum <= `OUTPUT_WIDTH'b0;
            result <= `OUTPUT_WIDTH'b0;
            done   <= 1'b0;
        end 
        else begin
            if(done) begin
                partial_sum <= mul_partial_sum;
                done <= 1'b0;
                cnt <= cnt + 1'b1;
            end
            else if (cnt == 2'd3) begin
                partial_sum <= (partial_sum << 2) + mul_partial_sum;   // 更新累加器（左移两位 + 部分积）
                cnt    <= 2'b00;
                done   <= 1'b1;
            end 
            else begin
                partial_sum <= (partial_sum << 2) + mul_partial_sum;
                cnt <= cnt + 1'b1;
            end
        end
    end

    assign a_o = a_reg;
    assign b_o = b_reg;
    assign result_o = valid_i ? partial_sum : `OUTPUT_WIDTH'b0;

endmodule
