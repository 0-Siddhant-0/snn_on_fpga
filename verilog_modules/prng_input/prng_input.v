//prng_input.v
//bernoulli draw per pixel: spike[i] = (rand8 < prob9[i])

module prng_input #(
    parameter integer num_pixels = 49,
    parameter integer data_width = 9
)(
    input                                   clk,
    input                                   rst,
    input                                   i_enable,
    input      [num_pixels*data_width-1:0]  i_pixel_data,
    output     [num_pixels-1:0]             o_input_spikes
);
    wire [7:0] rnd [0:num_pixels-1];

    genvar i;
    generate
        for (i=0;i<num_pixels;i=i+1) begin: lfsr_bank
            lfsr_8bit #(.seed((i+1) & 8'hff)) u_lfsr (
                .clk(clk), .rst(rst), .i_enable(i_enable), .o_rand_num(rnd[i])
            );
        end
    endgenerate

    generate
        for (i=0;i<num_pixels;i=i+1) begin: cmp
            wire [data_width-1:0] p = i_pixel_data[(i*data_width)+:data_width];
            wire [data_width-1:0] r = {{(data_width-8){1'b0}}, rnd[i]};
            assign o_input_spikes[i] = (r < p); // P(spike)=p/2^9
        end
    endgenerate
endmodule
