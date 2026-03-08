module pe (
    input                                       clk,
    input                                       rst,
    
    // every 4 cycles valid
    input                                       valid_i,
    
    // every 4 cycles data and weight update
    input       [7:0]               a_i,
    input       [7:0]               b_i,
    input       [1:0]              id_i,              //id for a_i and b_i, used for matching the result_o

    output      reg                             prop_valid,        //propagate valid for a_o, b_o
    output      [7:0]               a_o,
    output      [7:0]               b_o,
    output      [17:0]              result_o,
    output      reg                 result_enable,   //enable for result_o
    output      reg [1:0]               id_o               //id for result_o, used for matching the result_o
);
    
    reg [7:0] a_reg;
    reg [7:0] b_reg;
    reg [17:0] partial_sum;
    
    reg [1:0] cnt;                // cycle counter (0~3)
    reg [3:0] result_cnt;      // result_o counter (16 cycles)
    reg signed [17:0] accum;      // accumulator

    // Register inputs when valid_i is high
    always_ff @(posedge clk) begin
        if (rst) begin
            cnt <= 2'b00;
            accum <= 18'b0;
            partial_sum <= 18'b0;
            a_reg <= 8'b0;
            b_reg <= 8'b0;
            prop_valid <= 1'b0;
        end
        else if (cnt == 2'b00) begin
            prop_valid <= 1'b0;
            case (result_enable)
                1'b1: accum <= 18'b0; // Clear accumulator when starting a new multiplication
                1'b0: accum <= accum; // Hold the current value of the accumulator 
                default: accum <= accum;
            endcase
            if(valid_i) begin
                a_reg <= a_i;
                b_reg <= b_i;
                //reg_a <= a_reg;                                 // +a 
                //reg_2a <= {a_reg[16:0], 1'b0 };                 // +2a
                //reg_2a_n <= {{~a_reg[16:0] + 1'b1}, 1'b0 };     // -2a
                //reg_a_n <= {~a_reg[17], {~a_reg[16:0] + 1'b1}}; // -a
                case (b_i[7:5]) // Booth encoding for the top 3 bits
                    3'b000, 3'b111: partial_sum <= 18'b0;                                                 // +0
                    3'b001, 3'b010: partial_sum <= {{{10{a_i[7]}}, a_i}} << 2;                         // +a
                    3'b011:         partial_sum <= {{{{9{a_i[7]}}, a_i}, 1'b0 }} << 2;                 // +2a
                    3'b100:         partial_sum <= {{{ ~{{9{a_i[7]}}, a_i} + 1'b1}, 1'b0} } << 2;      // -2a
                    3'b101, 3'b110: partial_sum <= {{~a_i[7], { ~{{9{a_i[7]}}, a_i} + 1'b1}}} << 2;    // -a
                    default: partial_sum <= 18'b0;
                endcase
                cnt <= 2'b01;
            end
        end
        else if(cnt == 2'b01) begin
            case (b_reg[5:3]) // Booth encoding for the middle 3 bits
                3'b000, 3'b111: partial_sum <= partial_sum << 2;                                                 // +0
                3'b001, 3'b010: partial_sum <= {partial_sum + {{10{a_reg[7]}}, a_reg} } << 2;                         // +a
                3'b011:         partial_sum <= {partial_sum + {{{9{a_reg[7]}}, a_reg}, 1'b0 } }<< 2;                 // +2a
                3'b100:         partial_sum <= {partial_sum + {{ ~{{9{a_reg[7]}}, a_reg} + 1'b1}, 1'b0} } << 2;      // -2a
                3'b101, 3'b110: partial_sum <= {partial_sum + {~a_reg[7], { ~{{9{a_reg[7]}}, a_reg} + 1'b1}}} << 2;    // -a
                default: partial_sum <= partial_sum;
            endcase
            cnt <= 2'b10;
        end
        else if(cnt == 2'b10) begin
            case (b_reg[3:1]) // Booth encoding for the bottom 3 bits
                3'b000, 3'b111: partial_sum <= partial_sum <<2;                                                 // +0
                3'b001, 3'b010: partial_sum <= {partial_sum + {{10{a_reg[7]}}, a_reg} } << 2;                         // +a
                3'b011:         partial_sum <= {partial_sum + {{{9{a_reg[7]}}, a_reg}, 1'b0 } } << 2;                 // +2a
                3'b100:         partial_sum <= {partial_sum + {{ ~{{9{a_reg[7]}}, a_reg} + 1'b1}, 1'b0} } << 2;      // -2a
                3'b101, 3'b110: partial_sum <= {partial_sum + {~a_reg[7], { ~{{9{a_reg[7]}}, a_reg} + 1'b1}}} << 2;    // -a
                default: partial_sum <= partial_sum;
            endcase
            cnt <= 2'b11;
        end
        else if (cnt == 2'b11) begin
            case ({b_reg[1:0], 1'b0}) // Booth encoding for the finnal 3 bits
                3'b000, 3'b111: accum <= accum + partial_sum;                                                 // +0
                3'b001, 3'b010: accum <= accum + partial_sum + {{10{a_reg[7]}}, a_reg};                         // +a
                3'b011:         accum <= accum + partial_sum + {{{9{a_reg[7]}}, a_reg}, 1'b0 };                 // +2a
                3'b100:         accum <= accum + partial_sum + {{ ~{{9{a_reg[7]}}, a_reg} + 1'b1}, 1'b0};      // -2a
                3'b101, 3'b110: accum <= accum + partial_sum + {~a_reg[7], { ~{{9{a_reg[7]}}, a_reg} + 1'b1}};    // -a
                default: begin 
                    partial_sum <= partial_sum;
                    accum <= accum;
                end
            endcase
            cnt <= 2'b00;
            prop_valid <= 1'b1;
        end
    end

    //prop_valid generation for a_o, b_o
    // always_ff @( negedge clk ) begin
    //     if(rst) begin
    //         prop_valid <= 1'b0;
    //     end
    //     else if (cnt == 2'b11) begin
    //         prop_valid <= 1'b1;            //prop_valid is valid for 1 cycle
    //     end 
    //     else begin
    //         prop_valid <= 1'b0;
    //     end
    // end

    reg [1:0] id_i_reg;
    always_ff @( posedge clk ) begin
        if(rst) begin
            result_cnt <= 4'b0000;
            result_enable <= 1'b0;
            id_i_reg <= 2'b00;
            id_o <= 2'b00;
        end
        else if(result_cnt == 4'b1111) begin
            result_enable <= 1'b1;
            id_o <= id_i_reg; // output the id of the result when the result is valid
            result_cnt <= 4'b0000;
        end
        else if(valid_i) begin
            result_enable <= 1'b0;
            result_cnt <= result_cnt + 1'b1;
            id_i_reg <= id_i;
        end
        else if(result_cnt != 4'b0000) begin
            result_cnt <= result_cnt + 1'b1;
        end
        else if (result_cnt == 4'b0000) begin
            result_enable <= 1'b0;
            id_o <= 2'b00;
        end
    end

    assign a_o = prop_valid ? a_reg : 8'b0;
    assign b_o = prop_valid ? b_reg : 8'b0;
    assign result_o = result_enable ? accum : 18'b0;

endmodule