// 

module ctrl (
    input                                   clk,
    input                                   rst,

    input   wire    [1:0]                   id_i,
    input   wire    [7:0]                   input_i,
    input   wire    [1:0]                   inst_i,

    output  reg     [1:0]                   id_o,
    output  reg     [7:0]                   data_o,
    output  reg                             data_we_o,
    output  reg     [7:0]                   weight_o,
    output  reg                             weight_we_o,
    output  reg                             weight_req_o,
    output  reg                             valid_o,
    output  reg     [3:0]                   addr_o,
    output  reg     [3:0]                   w_addr_o,
    output  reg                             reset_o
);

    always_ff @(posedge clk) begin
        if (rst) begin
            id_o <= '0;
            data_o <= '0;
            data_we_o <= 1'b0;
            weight_o <= '0;
            weight_we_o <= 1'b0;
            weight_req_o <= 1'b0;
            valid_o <= 1'b0;
            addr_o <= '0;
            w_addr_o <= '0;
            reset_o <= 1'b0;
        end
        else if (inst_i == 2'b00) begin
        
        end
    end
    
endmodule