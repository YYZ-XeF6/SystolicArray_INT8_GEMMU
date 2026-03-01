module input (
    input clk,
    input rst,
    input [7:0]data_i,
    input start,

    output weight_wen,
    output [1:0]data_wen,

    output [7:0]data_o,
    output [1:0]col,
    output [1:0]row,

    input weight_valid,
    input [1:0]data_valid,
    output weight_input_complete,
    output [1:0]data_input_complete,
    output weight_input_start,

    output [7:0]id_o,
    output [1:0]data_id_wen,
);

logic [1:0]col;
logic [1:0]row;

logic [7:0]data_buf;

logic finish;

typedef enum logic [1:0] {
    IDLE = 2'b00,
    WRITE = 2'b01,
    WEIGHT_WRITE  = 2'b10,
    DATA_WRITE = 2'b11.
} state_t;
    
state_t state [2:0];

always_ff @(posedge clk) begin
    if (rst) begin
        // 复位初始化
        state <= IDLE
        row <= 0;
        col <= 0;
        weight_wen <= 0;
        data_wen <= 2'b0;
        data_o <= 7'b0;
        weight_input_complete <= 0;
        data_input_complete <= 2'b0;
        weight_input_start <= 0;
        id_o <= 8'b0;
        data_id_wen <= 2'b0;


    end    
    else begin
        unique case (state)
            IDLE: begin
                if (start) begin
                    row <= 0;           // 行复位
                    col <= 0;           // 列复位
                    if (id_reg == 8'hff) begin      // 权重输入
                        // 重置有效位
                        weight_input_start <= 1;
                        state <= WEIGHT_WRITE;
                    end
                    else begin                      // 数据输入
                        // 选择空闲缓冲区，写入id
                        data_id_wen <= (data_valid[0] == 0) ? 2'b01 : 2'b10;
                        id_o <= data_i;
                        state <= DATA_WRITE;
                    end
                end
            end
            WEIGHT_WRITE: begin
                weight_input_start <= 0;
                weight_wen <= 1;
                data_o <= data_i;
            end
            DATA_WRITE: begin
                data_id_wen <= 2'b0;
                id_o <= 8'b0;
                data_wen <= data_id_wen;
                data_o <= data_i;
            end
            WRITE: begin
                // 行列递增逻辑
                if (col == 3 & row == 3) begin
                    state <= IDLE;
                    weight_input_complete <= 1;
                    data_input_complete <= data_wen;
                    weight_wen <= 0;
                    data_wen <= 2'b0;
                    data_o <= 2'b0;
                end 
                else if (col == 3) begin
                    col <= 0;
                    row <= row + 1;
                end else begin
                    col <= col + 1; 
                end 
            end
            default: state <= IDLE;
        endcase
    end
end



endmodule