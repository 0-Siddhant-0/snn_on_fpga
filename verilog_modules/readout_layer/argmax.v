//argmax.v
//winner-take-all (WTA) classifier
//picks index of the largest 8-bit counter
//2-stage compare for timing

module argmax #(

    parameter integer num_counters  = 10,
    parameter integer counter_width = 8

)(

    input                                   clk,
    input                                   rst,
    input      [num_counters*counter_width-1:0] i_spike_counts,
    output reg [3:0]                            o_max_index

);

    wire [counter_width-1:0] cnt [0:num_counters-1];
    genvar i;
    generate
        for (i=0;i<num_counters;i=i+1) begin: unpack
            assign cnt[i] = i_spike_counts[(i*counter_width)+:counter_width];
        end
    endgenerate

    //stage 1: pick best in [0..4] and [5..9]
    reg [counter_width-1:0] s1v0, s1v1;
    reg [3:0]               s1i0, s1i1;

    integer j;
    always @* begin
        s1v0 = cnt[0]; s1i0 = 4'd0;
        for (j=1;j<5;j=j+1) if (cnt[j] > s1v0) begin s1v0 = cnt[j]; s1i0 = j[3:0]; end
        s1v1 = cnt[5]; s1i1 = 4'd5;
        for (j=6;j<10;j=j+1) if (cnt[j] > s1v1) begin s1v1 = cnt[j]; s1i1 = j[3:0]; end
    end

    reg [counter_width-1:0] r1v0, r1v1;
    reg [3:0]               r1i0, r1i1;
    always @(posedge clk) begin
        if (rst) begin
            r1v0<=0; r1i0<=0; r1v1<=0; r1i1<=0;
        end else begin
            r1v0<=s1v0; r1i0<=s1i0; r1v1<=s1v1; r1i1<=s1i1;
        end
    end

    //stage 2: final pick
    always @(posedge clk) begin
        if (rst) o_max_index <= 4'd0;
        else o_max_index <= (r1v0 >= r1v1) ? r1i0 : r1i1;
    end
endmodule
