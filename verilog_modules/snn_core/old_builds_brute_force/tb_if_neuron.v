//testbench_if_neuron.v
//TB for if_neuron :: fixed [3, -2, 1], bias=1, v_th=5

module testbench_if_neuron;

localparam integer NUM_INPUTS   = 3;
localparam integer WEIGHT_WIDTH = 9;
localparam integer BIAS_WIDTH   = 9;
localparam integer V_WIDTH      = 24;
localparam integer V_TH_WIDTH   = 9;
localparam integer CLK_PERIOD   = 10;  

reg                              clk = 1'b0;
reg                              rst = 1'b0;
reg                              i_enable = 1'b0;
reg                              i_neuron_reset = 1'b0;
reg        [NUM_INPUTS-1:0]      i_input_spikes = {NUM_INPUTS{1'b0}};
reg  signed [NUM_INPUTS*WEIGHT_WIDTH-1:0] i_weights;
reg  signed [BIAS_WIDTH-1:0]     i_bias;
reg  signed [V_TH_WIDTH-1:0]     i_v_th;
wire                             o_spike_out;

if_neuron #(
    .NUM_INPUTS  (NUM_INPUTS),
    .WEIGHT_WIDTH(WEIGHT_WIDTH),
    .BIAS_WIDTH  (BIAS_WIDTH),
    .V_WIDTH     (V_WIDTH),
    .V_TH_WIDTH  (V_TH_WIDTH)
) dut (
    .clk           (clk),
    .rst           (rst),
    .i_enable      (i_enable),
    .i_neuron_reset(i_neuron_reset),
    .i_input_spikes(i_input_spikes),
    .i_weights     (i_weights),
    .i_bias        (i_bias),
    .i_v_th        (i_v_th),
    .o_spike_out   (o_spike_out)
);

always #(CLK_PERIOD/2) clk = ~clk;

initial begin

    i_weights = {9'sh001, 9'shFFE, 9'sh003}; 
    i_bias    = 9'sh001;                  
    i_v_th    = 9'sh005;                

    rst = 1'b1;
    #(CLK_PERIOD);
    rst = 1'b0;
    i_neuron_reset = 1'b0;

    // step 1 :: [0,0,0] → expect 0
    i_input_spikes = 3'b000;
    i_enable = 1'b1;
    #(CLK_PERIOD);
    check_spike(1'b0);

    // step 2 :: [1,0,0] → expect 1
    i_input_spikes = 3'b001; // LSB = input0
    #(CLK_PERIOD);
    check_spike(1'b1);

    // step 3 :: [0,1,0] → expect 0
    i_input_spikes = 3'b010;
    #(CLK_PERIOD);
    check_spike(1'b0);

    // step 4 :: [1,1,0] → expect 0
    i_input_spikes = 3'b011;
    #(CLK_PERIOD);
    check_spike(1'b0);

    // step 5 :: [1,1,1] → expect 0
    i_input_spikes = 3'b111;
    #(CLK_PERIOD);
    check_spike(1'b0);

    // neuron soft reset
    i_neuron_reset = 1'b1;
    #(CLK_PERIOD);
    i_neuron_reset = 1'b0;

    $display("if_neuron TB finished. Inspect waveforms for V.");
    $finish;
end

task check_spike;
    input expected;
    begin
        if (o_spike_out === expected)
            $display("PASS @%0t :: spike=%b (exp=%b)", $time, o_spike_out, expected);
        else
            $display("FAIL @%0t :: spike=%b (exp=%b)", $time, o_spike_out, expected);
    end
endtask

endmodule
