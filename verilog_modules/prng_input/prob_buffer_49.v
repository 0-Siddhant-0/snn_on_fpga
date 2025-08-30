//prob_buffer_49.v
//q9 = px + (px>=128)  
//9-bit prob from 8-bit pixel
//non-linear probability mapping

module prob_buffer_49 (
    input               clk,
    input               rst,
    input               i_wr_en,
    input       [5:0]   i_wr_addr,
    input       [7:0]   i_wr_data,
    input               i_rd_en,
    input       [5:0]   i_rd_addr,
    output reg  [8:0]   o_rd_q,
    output      [49*9-1:0] o_probs_q9
);
    reg [8:0] q [0:48];

    integer k;
    always @(posedge clk) begin
        if (rst) begin
            for (k=0;k<49;k=k+1) q[k] <= 9'd0;
            o_rd_q <= 9'd0;
        end else begin
            if (i_wr_en) q[i_wr_addr] <= {1'b0,i_wr_data} + {8'b0,i_wr_data[7]};
            if (i_rd_en) o_rd_q <= q[i_rd_addr];
        end
    end

    genvar i;
    generate
        for (i=0;i<49;i=i+1) begin: pack
            assign o_probs_q9[(i*9)+:9] = q[i];
        end
    endgenerate
endmodule
