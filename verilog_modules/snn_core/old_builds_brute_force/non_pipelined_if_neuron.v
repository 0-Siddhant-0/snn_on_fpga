// if_neuron.v
//cannot work on basys3 with 100Mhz clock cycle!
//
module if_neuron #(
    parameter integer NUM_INPUTS   = 49,  
    parameter integer WEIGHT_WIDTH = 9,   
    parameter integer BIAS_WIDTH   = 9,  
    parameter integer V_WIDTH      = 24,  
    parameter integer V_TH_WIDTH   = 9   
)(
    input                               clk,
    input                               rst,             
    input                               i_enable,        
    input                               i_neuron_reset,  
    input      [NUM_INPUTS-1:0]         i_input_spikes,  
    input      [NUM_INPUTS*WEIGHT_WIDTH-1:0] i_weights,  
    input  signed [BIAS_WIDTH-1:0]      i_bias,        
    input  signed [V_TH_WIDTH-1:0]      i_v_th,         
    output                              o_spike_out    
);

reg signed [V_WIDTH-1:0] r_membrane_potential = {V_WIDTH{1'b0}}; 
reg                      r_spike_out          = 1'b0;           

wire signed [V_WIDTH-1:0] w_weighted_sum;

generate
    genvar i;
    wire signed [WEIGHT_WIDTH-1:0] selected_weights [NUM_INPUTS-1:0];
    wire signed [V_WIDTH-1:0]      sum_tree         [NUM_INPUTS-1:0];

    for (i = 0; i < NUM_INPUTS; i = i + 1) begin : dot_product_logic
        assign selected_weights[i] = i_input_spikes[i]
                                   ? i_weights[(i*WEIGHT_WIDTH) +: WEIGHT_WIDTH]
                                   : {WEIGHT_WIDTH{1'b0}};

        if (i == 0) begin
            assign sum_tree[i] = {{(V_WIDTH-WEIGHT_WIDTH){selected_weights[i][WEIGHT_WIDTH-1]}}, selected_weights[i]};
        end else begin
            assign sum_tree[i] = sum_tree[i-1]
                               + {{(V_WIDTH-WEIGHT_WIDTH){selected_weights[i][WEIGHT_WIDTH-1]}}, selected_weights[i]};
        end
    end

    assign w_weighted_sum = sum_tree[NUM_INPUTS-1];
endgenerate

always @(posedge clk or posedge rst) begin
    if (rst) begin
        r_membrane_potential <= {V_WIDTH{1'b0}};
        r_spike_out          <= 1'b0;
    end else if (i_neuron_reset) begin
        r_membrane_potential <= {V_WIDTH{1'b0}};
        r_spike_out          <= 1'b0;
    end else if (i_enable) begin
        if ((r_membrane_potential + w_weighted_sum + i_bias) >= i_v_th) begin
            r_spike_out          <= 1'b1;
            r_membrane_potential <= (r_membrane_potential + w_weighted_sum + i_bias) - i_v_th;
        end else begin
            r_spike_out          <= 1'b0;
            r_membrane_potential <=  r_membrane_potential + w_weighted_sum + i_bias;
        end
    end else begin
        r_membrane_potential <= r_membrane_potential;
        r_spike_out          <= 1'b0;
    end
end

assign o_spike_out = r_spike_out;

endmodule

