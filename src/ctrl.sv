// 

module ctrl (
    input                                   clk,
    input                                   rst,

    input   wire    [1:0]                   id_i,
    input   wire    [7:0]                   input_i,
    input   wire                            inst_i,

    output  reg     [1:0]                   id_o,
    output  reg     [7:0]                   data_o,
    output  reg     [3:0]                   d_addr_o,
    output  reg                             data_we_o,

    output  reg     [7:0]                   weight_o,
    output  reg     [3:0]                   w_addr_o,
    output  reg                             weight_we_o,
    output  reg                             weight_req_o,

    output  reg                             valid_o,
    output  reg                             reset_o
);

    reg [3:0] addr;

    always_ff @(posedge clk) begin
        if (rst) begin
            id_o <= '0;
            data_o <= '0;
            d_addr_o <= '0;
            data_we_o <= '0;

            weight_o <= '0;
            w_addr_o <= '0;
            weight_we_o <= '0;
            weight_req_o <= '0;

            valid_o <= '0;
            reset_o <= '0;

            addr <= '0;
        end
        else if (inst_i == 1'b1) begin : write_weight
            id_o <= '0;
            data_o <= '0;
            d_addr_o <= '0;
            data_we_o <= '0;
            
            weight_o <= input_i;
            w_addr_o <= addr;
            weight_we_o <= 1'b1;
            weight_req_o <= 1'b0;

            valid_o <= 1'b1;
            reset_o <= 1'b0;

            addr <= addr + |id_i;
        end
        else if (inst_i == 1'b0) begin : write_data
            id_o <= id_i;
            data_o <= input_i;
            d_addr_o <= addr;
            data_we_o <= 1'b1;

            weight_o <= '0;
            w_addr_o <= '0;
            weight_we_o <= 1'b0;
            weight_req_o <= 1'b1;

            valid_o <= 1'b1;
            reset_o <= 1'b0;

            addr <= addr + |id_i;
        end
    end
    
endmodule