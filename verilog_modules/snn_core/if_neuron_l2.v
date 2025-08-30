//if_neuron_l2.v
//identical to l1 mac, sized for 20 inputs 

module if_neuron_l2 #(

    parameter integer num_inputs = 20,
    parameter integer weight_w   = 16,
    parameter integer bias_w     = 16,
    parameter integer v_w        = 32

)(

    input                           clk,
    input                           rst,
    input                           i_start_calc,
    input      [num_inputs-1:0]     i_input_spikes,
    input      [num_inputs*weight_w-1:0] i_weights,
    input  signed [bias_w-1:0]      i_bias,
    output reg                      o_calc_done,
    output reg  signed [v_w-1:0]    o_current_result

);

    localparam s_idle=1'b0, s_calc=1'b1;
    reg st=s_idle;
    reg signed [v_w-1:0] acc;
    reg [5:0] idx; 

    wire signed [weight_w-1:0] w_slice = $signed(i_weights[(idx*weight_w)+:weight_w]);
    wire signed [v_w-1:0] w_ext = {{(v_w-weight_w){w_slice[weight_w-1]}}, w_slice};
    wire signed [v_w-1:0] b_ext = {{(v_w-bias_w){i_bias[bias_w-1]}}, i_bias};
    wire signed [v_w-1:0] addend = i_input_spikes[idx] ? w_ext : {v_w{1'b0}};
    wire signed [v_w-1:0] next_acc = acc + addend;

    always @(posedge clk) begin
        if (rst) begin
            st<=s_idle; acc<='0; idx<=0; o_calc_done<=0; o_current_result<='0;
        end else begin
            o_calc_done<=0;
            case (st)
            s_idle: if (i_start_calc) begin
                acc<='0; idx<=0; st<=s_calc;
            end
            s_calc: begin
                if (idx==(num_inputs-1)) begin
                    o_current_result <= next_acc + b_ext;
                    o_calc_done <= 1; st<=s_idle;
                end else begin
                    acc <= next_acc; idx <= idx + 1;
                end
            end
            endcase
        end
    end
endmodule
