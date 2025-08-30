//snn_core_top.v
//per step: prng -> l1 -> l2 -> count; repeat N; argmax at the end

module snn_core_top #(
    parameter integer num_pixels     = 49,
    parameter integer num_l1_neurons = 20,
    parameter integer num_l2_neurons = 10,
    parameter integer cnt_width      = 8
)(
    input  wire                       clk,
    input  wire                       rst,

    //pixel buffer access 
    input  wire                       i_pix_wr_en,
    input  wire [5:0]                 i_pix_wr_addr,
    input  wire [7:0]                 i_pix_wr_data,
    input  wire                       i_pix_rd_en,
    input  wire [5:0]                 i_pix_rd_addr,
    output wire [8:0]                 o_pix_rd_q,

    //run control
    input  wire                       i_start,          //pulse -> run i_timesteps
    input  wire [15:0]                i_timesteps,
    output reg                        o_busy,
    output reg                        o_done,           //1-cycle pulse when finished

    //results
    output wire [num_l2_neurons*cnt_width-1:0] o_counts_bus,
    output wire [3:0]                           o_label
);
    //pixel prob buffer (9-bit q = px + (px>=128))
    wire [num_pixels*9-1:0] probs_q9;
    prob_buffer_49 u_pbuf (
        .clk(clk), .rst(rst),
        .i_wr_en(i_pix_wr_en), .i_wr_addr(i_pix_wr_addr), .i_wr_data(i_pix_wr_data),
        .i_rd_en(i_pix_rd_en), .i_rd_addr(i_pix_rd_addr), .o_rd_q(o_pix_rd_q),
        .o_probs_q9(probs_q9)
    );

    //prng -> bernoulli spikes: spike[i] = (rand8 < prob9[i])
    reg  prng_step;
    wire [num_pixels-1:0] in_spikes;
    prng_input #(.num_pixels(num_pixels)) u_prng (
        .clk(clk), .rst(rst),
        .i_enable(prng_step),
        .i_pixel_data(probs_q9),
        .o_input_spikes(in_spikes)
    );

    //layer_1
    reg  state_reset;
    reg  l1_start;
    wire [num_l1_neurons-1:0] l1_spikes;
    wire l1_done;
    snn_layer_1 #(.num_neurons(num_l1_neurons), .num_inputs(num_pixels)) u_l1 (
        .clk(clk), .rst(rst),
        .i_state_reset(state_reset),
        .i_start_timestep(l1_start),
        .i_input_spikes(in_spikes),
        .o_layer_spikes(l1_spikes),
        .o_timestep_done(l1_done)
    );

    //layer_2
    reg  l2_start;
    wire [num_l2_neurons-1:0] l2_spikes;
    wire l2_done;
    snn_layer_2 #(.num_neurons(num_l2_neurons), .num_inputs(num_l1_neurons)) u_l2 (
        .clk(clk), .rst(rst),
        .i_state_reset(state_reset),
        .i_start_timestep(l2_start),
        .i_input_spikes(l1_spikes),
        .o_layer_spikes(l2_spikes),
        .o_timestep_done(l2_done)
    );

    //counters + argmax
    reg  cnt_rst, cnt_en;
    output_spike_counters #(.num_counters(num_l2_neurons), .counter_width(cnt_width)) u_cnt (
        .clk(clk), .rst(rst),
        .i_count_reset(cnt_rst),
        .i_count_enable(cnt_en),
        .i_spike_vector(l2_spikes),
        .o_spike_counts(o_counts_bus)
    );

    argmax #(.num_counters(num_l2_neurons), .counter_width(cnt_width)) u_amax (
        .clk(clk), .rst(rst),
        .i_spike_counts(o_counts_bus),
        .o_max_index(o_label)
    );

    //controller (10 states)
    //idle -> clear -> prng -> l1s -> l1w -> l2s -> l2w -> count -> next -> done(if steps_left > 1: -- & loop)-> idle
    localparam [3:0]
      s_idle   = 4'd0,
      s_clear  = 4'd1,
      s_prng   = 4'd2,
      s_l1s    = 4'd3,
      s_l1w    = 4'd4,
      s_l2s    = 4'd5,
      s_l2w    = 4'd6,
      s_count  = 4'd7,
      s_next   = 4'd8,
      s_done   = 4'd9;

    reg [3:0] st;
    reg [15:0] steps_left;

    always @(posedge clk) begin
        if (rst) begin

            st <= s_idle; steps_left <= 0;
            prng_step <= 0; l1_start <= 0; l2_start <= 0;
            state_reset <= 0; cnt_rst <= 0; cnt_en <= 0;
            o_busy <= 0; o_done <= 0;

        end else begin
            prng_step <= 0; l1_start <= 0; l2_start <= 0;
            state_reset <= 0; cnt_rst <= 0; cnt_en <= 0;
            o_done <= 0;

            case (st)
            s_idle: begin
                o_busy <= 0;
                if (i_start) begin
                    state_reset <= 1; cnt_rst <= 1; steps_left <= i_timesteps;
                    o_busy <= 1; st <= s_clear;
                end
            end
            s_clear: begin
                o_busy <= 1; st <= s_prng;
            end
            s_prng: begin
                o_busy <= 1; prng_step <= 1; st <= s_l1s;
            end
            s_l1s: begin
                o_busy <= 1; l1_start <= 1; st <= s_l1w;
            end
            s_l1w: begin
                o_busy <= 1; if (l1_done) st <= s_l2s;
            end
            s_l2s: begin
                o_busy <= 1; l2_start <= 1; st <= s_l2w;
            end
            s_l2w: begin
                o_busy <= 1; if (l2_done) st <= s_count;
            end
            s_count: begin
                o_busy <= 1; cnt_en <= 1; st <= s_next;
            end
            s_next: begin
                o_busy <= 1;
                if (steps_left > 16'd1) begin
                    steps_left <= steps_left - 16'd1; st <= s_prng;
                end else begin
                    st <= s_done;
                end
            end
            s_done: begin
                o_done <= 1; o_busy <= 0; st <= s_idle;
            end
            default: st <= s_idle;
            endcase
        end
    end
endmodule
