//output_spike_counters.v
//per-class spike counter
//increments if spike bit is 1 when enabled

module output_spike_counters #(

    parameter integer num_counters  = 10,
    parameter integer counter_width = 8

)(

    input                             clk,
    input                             rst,
    input                             i_count_reset,
    input                             i_count_enable,
    input      [num_counters-1:0]     i_spike_vector,
    output reg [num_counters*counter_width-1:0] o_spike_counts

);
    reg [counter_width-1:0] c [0:num_counters-1];

    integer i;
    always @(posedge clk) begin
        if (rst || i_count_reset) begin
            for (i=0;i<num_counters;i=i+1) c[i] <= '0;
        end else if (i_count_enable) begin
            for (i=0;i<num_counters;i=i+1) c[i] <= c[i] + (i_spike_vector[i] ? 1'b1 : 1'b0); //c[i](t+1) = c[i](t) + s[i](t)
        end
        for (i=0;i<num_counters;i=i+1) o_spike_counts[(i*counter_width)+:counter_width] <= c[i]; 
    end

endmodule
