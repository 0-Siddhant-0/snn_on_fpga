//lfsr_8bit.v
//taps x^8 + x^4 + x^3 + x^2 + 1  (max for 8-bit)

module lfsr_8bit #(
    parameter [7:0] seed = 8'ha8
)(
    input        clk,
    input        rst,
    input        i_enable,
    output reg [7:0] o_rand_num
);
    wire [7:0] nz = (seed==8'h00) ? 8'ha8 : seed;
    always @(posedge clk) begin
        if (rst) o_rand_num <= nz;
        else if (i_enable) o_rand_num <= {o_rand_num[6:0], (o_rand_num[7]^o_rand_num[3]^o_rand_num[2]^o_rand_num[1])};
    end
endmodule
