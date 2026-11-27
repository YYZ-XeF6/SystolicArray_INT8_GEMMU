module ctrl (
    input                                   clk,
    input                                   rst,

    input   logic    [1:0]                   id_i,
    input   logic    [7:0]                   input_i,
    input   logic                            inst_i,

    output  logic     [1:0]                   id_o,
    output  logic     [7:0]                   data_o,
    output  logic     [1:0]                   data_addr_o,
    output  logic                             data_we_o,
    output  logic                             data_valid_o,

    output  logic     [7:0]                   weight_o,
    output  logic     [3:0]                   weight_addr_o,
    output  logic                             weight_we_o,
    output  logic     [1:0]                   weight_r_addr_o,

    output  logic                             flush_o
);

    logic [3:0] weight_counter;      // 权重写地址计数器
    logic [3:0] data_counter; 
    logic [1:0] weight_r_addr;
    
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            id_o <= 2'b0;
            data_o <= 8'b0;
            data_addr_o <= 2'b0;
            data_we_o <= 1'b0;
            weight_o <= 8'b0;
            weight_addr_o <= 4'b0;
            weight_we_o <= 1'b0;
            data_valid_o <= 1'b0;
            flush_o <= 1'b0;
            weight_counter <= 4'b0;
            weight_r_addr <= 2'b0;
            weight_r_addr_o <= 2'b0;
        end else begin
            // 默认输出清零
            data_we_o <= 1'b0;
            weight_we_o <= 1'b0;
            flush_o <= 1'b0;
            
            // 处理权重写入指令 (inst_i=1, 高优先级)
            if (inst_i) begin
                flush_o <= 1'b1;
                
                // 写入权重数据
                weight_o <= input_i;
                weight_addr_o <= weight_counter;
                weight_we_o <= 1'b1;
                
                // 更新权重地址计数器 (0-15循环)
                weight_counter <= (weight_counter == 4'd15) ? 4'd0 : weight_counter + 4'd1;
                
                // 权重写入时重置读地址
                weight_r_addr <= 2'b0;
                weight_r_addr_o <= 2'b0;
                
            end 
            // 处理数据写入指令 (inst_i=0, 低优先级)
            else begin  // 只在没有权重写入时处理数据
                // 检查id是否有效 (id_i != 2'b00)
                if (id_i != 2'b00) begin
                    data_valid_o <= 1'b1;
                    data_we_o <= 1'b1;
                    
                    // 传递数据和id
                    id_o <= id_i;
                    data_o <= input_i;
                    data_addr_o <= data_counter;

                    // data_counter回绕时自增weight_r_addr（向量收集完成）
                    if (data_counter == 2'b11) begin
                        weight_r_addr <= weight_r_addr + 2'd1;
                        weight_r_addr_o <= weight_r_addr + 2'd1;
                    end

                    //更新data_counter
                    data_counter <= (data_counter == 2'b11) ? 2'b0 : data_counter + 2'b1;
                end
                else begin
                    data_valid_o <= 1'b0;
                end
            end
        end
    end
    
endmodule
