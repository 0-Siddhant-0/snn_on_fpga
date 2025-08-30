//snn_layer_1.v
//integrate-and-fire over 49 inputs -> 20 neurons
//dot = b + sum_j (x_j * w_j) with x_j ∈ {0,1}
//v[n] <- v[n] + dot; if v[n] >= vth then spike=1 and v[n] <- v[n] - vth else spike=0
//fsm: idle -> load -> start -> calc -> upd -> done -> idle

module snn_layer_1 #(

parameter integer num_neurons  = 20,
parameter integer num_inputs   = 49,
parameter integer weight_w     = 16,
parameter integer bias_w       = 16,
parameter integer v_w          = 32,
parameter integer vth_w        = 16

)(

input                       clk,
input                       rst,
input                       i_state_reset,
input                       i_start_timestep,
input      [num_inputs-1:0] i_input_spikes,
output reg [num_neurons-1:0] o_layer_spikes,
output reg                  o_timestep_done

);

localparam [2:0] s_idle=3'd0, s_load=3'd1, s_start=3'd2, s_calc=3'd3, s_upd=3'd4, s_done=3'd5;
reg [2:0] st = s_idle;

localparam integer total_w = num_neurons*num_inputs;

//weight/bias/threshold roms (block rom for weights)

(* rom_style="block" *) reg signed [weight_w-1:0] rom_w [0:total_w-1];
reg signed [bias_w-1:0] rom_b [0:num_neurons-1];
reg signed [vth_w-1:0]  rom_vth [0:1];

initial begin
    $readmemh("weights_layer1.mem", rom_w);
    $readmemh("biases_layer1.mem",  rom_b);
    $readmemh("thresholds.mem",     rom_vth);
end

reg [num_inputs-1:0] step_x;
reg signed [v_w-1:0] v [0:num_neurons-1];
reg [4:0] nidx;

reg [num_inputs*weight_w-1:0] w_vec;
reg signed [bias_w-1:0] b_val;
wire [num_inputs*weight_w-1:0] w_pack;
wire signed [bias_w-1:0]       b_cur = rom_b[nidx];

genvar j;
generate
    for (j=0;j<num_inputs;j=j+1) begin: pack
        assign w_pack[(j*weight_w)+:weight_w] = rom_w[nidx*num_inputs + j];
    end
endgenerate

//sequential mac across inputs (49 cycles): dot_cur = b + sum(x*w)
wire calc_done;
wire signed [v_w-1:0] dot_cur;
reg start_calc;

if_neuron_l1 #(
    .num_inputs(num_inputs),
    .weight_w(weight_w),
    .bias_w(bias_w),
    .v_w(v_w)
) mac_l1 (
    .clk(clk), .rst(rst),
    .i_start_calc(start_calc),
    .i_input_spikes(step_x),
    .i_weights(w_vec),
    .i_bias(b_val),
    .o_calc_done(calc_done),
    .o_current_result(dot_cur)
);

integer i;

always @(posedge clk) begin
    if (rst || i_state_reset) begin
        //reset fsm, per-neuron state, outputs
        st <= s_idle; nidx <= 0; o_timestep_done <= 0; o_layer_spikes <= '0;
        start_calc <= 0; w_vec <= '0; b_val <= '0; step_x <= '0;
        for (i=0;i<num_neurons;i=i+1) v[i] <= '0;
    end else begin
        o_timestep_done <= 0;
        start_calc <= 0;

        case (st)
        //idle: wait for a new timestep start; snapshot input spikes
        s_idle: if (i_start_timestep) begin
            step_x <= i_input_spikes; o_layer_spikes <= '0; nidx <= 0; st <= s_load;
        end

        //load: present weights/bias for current neuron to mac
        s_load: begin
            w_vec <= w_pack; b_val <= b_cur; st <= s_start;
        end

        //start: kick off mac accumulation for this neuron
        s_start: begin
            start_calc <= 1; st <= s_calc;
        end

        //calc: wait for mac to finish (sequential sum over inputs)
        s_calc: if (calc_done) st <= s_upd;

        //upd: update membrane and spike according to vth -> scan next neuron
        s_upd: begin
            //vsum = v[n] + dot
            reg signed [v_w-1:0] vprev, vsum, vth;
            vprev = v[nidx];
            vsum  = vprev + dot_cur;
            vth   = $signed(rom_vth[0]); 
            if (vsum >= vth) begin
                o_layer_spikes[nidx] <= 1;
                v[nidx] <= vsum - vth;
            end else begin
                o_layer_spikes[nidx] <= 0;
                v[nidx] <= vsum;
            end
            if (nidx < num_neurons-1) begin
                nidx <= nidx + 1; st <= s_load;
            end else begin
                st <= s_done;
            end
        end

        //done
        s_done: begin
            o_timestep_done <= 1; st <= s_idle;
        end
        endcase
    end
end

endmodule

