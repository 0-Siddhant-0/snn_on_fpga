//if_neuron_l1.v
//mac for one l1 neuron over 49 inputs (sequential accumulation)
//dot = b + sum_{j=0..m-1} x[j]*w[j], with x[j] ∈ {0,1}
//fsm: idle -> calc -> idle (o_calc_done pulses 1 cycle at end)

module if_neuron_l1 #(

parameter integer num_inputs = 49,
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

//accumulator and input index (0..num_inputs-1)
reg signed [v_w-1:0] acc;
reg [5:0] idx; // up to 49

//sign-extend current weight and bias to v_w
wire signed [weight_w-1:0] w_slice = $signed(i_weights[(idx*weight_w)+:weight_w]);
wire signed [v_w-1:0] w_ext = {{(v_w-weight_w){w_slice[weight_w-1]}}, w_slice};
wire signed [v_w-1:0] b_ext = {{(v_w-bias_w){i_bias[bias_w-1]}}, i_bias};

//addend is either weight or zero depending on spike bit
wire signed [v_w-1:0] addend = i_input_spikes[idx] ? w_ext : {v_w{1'b0}};
wire signed [v_w-1:0] next_acc = acc + addend;

always @(posedge clk) begin
    if (rst) begin
        st<=s_idle; acc<='0; idx<=0; o_calc_done<=0; o_current_result<='0;
    end else begin
        o_calc_done<=0;

        case (st)
        //idle: wait for start, clear acc/index
        s_idle: if (i_start_calc) begin
            acc<='0; idx<=0; st<=s_calc;
        end

        //calc: march idx across inputs, fold in weight when spike=1
        s_calc: begin
            if (idx==(num_inputs-1)) begin
                //final cycle: add bias and finish
                o_current_result <= next_acc + b_ext; //dot = ∑(x*w) + b
                o_calc_done <= 1; st<=s_idle;
            end else begin
                acc <= next_acc; idx <= idx + 1;
            end
        end
        endcase
    end
end

endmodule

