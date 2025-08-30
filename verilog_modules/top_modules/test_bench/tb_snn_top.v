// tb_core_top.v
`timescale 1ns/1ps

module tb_core_top;
    reg clk = 1'b0;
    always #5 clk = ~clk; 
    reg rst;

    reg        p_wr_en;
    reg [5:0]  p_wr_addr;
    reg [7:0]  p_wr_data;
    reg        p_rd_en;
    reg [5:0]  p_rd_addr;
    wire [8:0] p_rd_q;

    reg        start;
    reg [15:0] timesteps;
    wire       busy;
    wire       done;

    wire [10*8-1:0] counts_bus;
    wire [3:0]      label;

    snn_core_top #(
        .cnt_width(8) 
    ) u_core (
        .clk(clk), .rst(rst),
        .i_pix_wr_en(p_wr_en),
        .i_pix_wr_addr(p_wr_addr),
        .i_pix_wr_data(p_wr_data),
        .i_pix_rd_en(p_rd_en),
        .i_pix_rd_addr(p_rd_addr),
        .o_pix_rd_q(p_rd_q),

        .i_start(start),
        .i_timesteps(timesteps),
        .o_busy(busy),
        .o_done(done),

        .o_counts_bus(counts_bus),
        .o_label(label)
    );

    task wr_pix(input [5:0] idx, input [7:0] val);
    begin
        @(negedge clk);
        p_wr_en   = 1'b1;
        p_wr_addr = idx;
        p_wr_data = val;
        @(negedge clk);
        p_wr_en   = 1'b0;
    end
    endtask

    task rd_q(input [5:0] idx);
    begin
        @(negedge clk);
        p_rd_en   = 1'b1;
        p_rd_addr = idx;
        @(negedge clk);
        p_rd_en   = 1'b0;
        $display("PBUF[%0d] -> q9=%0d (0x%0h)", idx, p_rd_q, p_rd_q);
    end
    endtask

    // --- image #1 --- (label = 7)
    localparam [3:0] expected1 = 4'd7;
    reg [7:0] img1 [0:48];
    initial begin
        img1[ 0]=8'd0;   img1[ 1]=8'd0;   img1[ 2]=8'd0;   img1[ 3]=8'd0;   img1[ 4]=8'd0;   img1[ 5]=8'd0;   img1[ 6]=8'd0;
        img1[ 7]=8'd0;   img1[ 8]=8'd185; img1[ 9]=8'd159; img1[10]=8'd0;   img1[11]=8'd0;   img1[12]=8'd0;   img1[13]=8'd0;
        img1[14]=8'd0;   img1[15]=8'd254; img1[16]=8'd254; img1[17]=8'd254; img1[18]=8'd254; img1[19]=8'd254; img1[20]=8'd0;
        img1[21]=8'd0;   img1[22]=8'd0;   img1[23]=8'd0;   img1[24]=8'd0;   img1[25]=8'd255; img1[26]=8'd83;  img1[27]=8'd0;
        img1[28]=8'd0;   img1[29]=8'd0;   img1[30]=8'd0;   img1[31]=8'd254; img1[32]=8'd254; img1[33]=8'd0;   img1[34]=8'd0;
        img1[35]=8'd0;   img1[36]=8'd0;   img1[37]=8'd133; img1[38]=8'd254; img1[39]=8'd35;  img1[40]=8'd0;   img1[41]=8'd0;
        img1[42]=8'd0;   img1[43]=8'd0;   img1[44]=8'd254; img1[45]=8'd254; img1[46]=8'd0;   img1[47]=8'd0;   img1[48]=8'd0;
    end

    // --- image #2 --- (label = 2)
    localparam [3:0] expected2 = 4'd2;
    reg [7:0] img2 [0:48];
    initial begin
        img2[ 0]=8'd0;   img2[ 1]=8'd0;   img2[ 2]=8'd125; img2[ 3]=8'd255; img2[ 4]=8'd93;  img2[ 5]=8'd0;   img2[ 6]=8'd0;
        img2[ 7]=8'd0;   img2[ 8]=8'd77;  img2[ 9]=8'd253; img2[10]=8'd253; img2[11]=8'd253; img2[12]=8'd0;   img2[13]=8'd0;
        img2[14]=8'd0;   img2[15]=8'd0;   img2[16]=8'd31;  img2[17]=8'd253; img2[18]=8'd253; img2[19]=8'd0;   img2[20]=8'd0;
        img2[21]=8'd0;   img2[22]=8'd0;   img2[23]=8'd253; img2[24]=8'd253; img2[25]=8'd0;   img2[26]=8'd0;   img2[27]=8'd0;
        img2[28]=8'd0;   img2[29]=8'd0;   img2[30]=8'd253; img2[31]=8'd141; img2[32]=8'd20;  img2[33]=8'd150; img2[34]=8'd150;
        img2[35]=8'd0;   img2[36]=8'd0;   img2[37]=8'd253; img2[38]=8'd253; img2[39]=8'd253; img2[40]=8'd253; img2[41]=8'd253;
        img2[42]=8'd0;   img2[43]=8'd0;   img2[44]=8'd0;   img2[45]=8'd0;   img2[46]=8'd0;   img2[47]=8'd0;   img2[48]=8'd0;
    end

    // --- image #3 --- (label = 1)
    localparam [3:0] expected3 = 4'd1;
    reg [7:0] img3 [0:48];
    initial begin
        img3[ 0]=8'd0;   img3[ 1]=8'd0;   img3[ 2]=8'd0;   img3[ 3]=8'd0;   img3[ 4]=8'd0;   img3[ 5]=8'd0;   img3[ 6]=8'd0;
        img3[ 7]=8'd0;   img3[ 8]=8'd0;   img3[ 9]=8'd0;   img3[10]=8'd45;  img3[11]=8'd254; img3[12]=8'd0;   img3[13]=8'd0;
        img3[14]=8'd0;   img3[15]=8'd0;   img3[16]=8'd0;   img3[17]=8'd254; img3[18]=8'd254; img3[19]=8'd0;   img3[20]=8'd0;
        img3[21]=8'd0;   img3[22]=8'd0;   img3[23]=8'd0;   img3[24]=8'd255; img3[25]=8'd77;  img3[26]=8'd0;   img3[27]=8'd0;
        img3[28]=8'd0;   img3[29]=8'd0;   img3[30]=8'd0;   img3[31]=8'd254; img3[32]=8'd0;   img3[33]=8'd0;   img3[34]=8'd0;
        img3[35]=8'd0;   img3[36]=8'd0;   img3[37]=8'd215; img3[38]=8'd254; img3[39]=8'd0;   img3[40]=8'd0;   img3[41]=8'd0;
        img3[42]=8'd0;   img3[43]=8'd0;   img3[44]=8'd0;   img3[45]=8'd0;   img3[46]=8'd0;   img3[47]=8'd0;   img3[48]=8'd0;
    end

    localparam integer timesteps_per_img = 128;

    task run_image(input [3:0] expected_label, input integer which);
        integer k;
    begin
        case (which)
            0: for (k=0;k<49;k=k+1) wr_pix(k, img1[k]);
            1: for (k=0;k<49;k=k+1) wr_pix(k, img2[k]);
            2: for (k=0;k<49;k=k+1) wr_pix(k, img3[k]);
            default: ;
        endcase

        timesteps = timesteps_per_img;
        @(negedge clk); start = 1'b1;
        @(negedge clk); start = 1'b0;

        wait(done == 1'b1);
        @(negedge clk);

        $display("=== IMAGE #%0d (T=%0d) ===", which+1, timesteps_per_img);
        $display("Counts[0..9] = %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
                 counts_bus[7:0],   counts_bus[15:8], counts_bus[23:16], counts_bus[31:24], counts_bus[39:32],
                 counts_bus[47:40], counts_bus[55:48], counts_bus[63:56], counts_bus[71:64], counts_bus[79:72]);
        $display("Pred Label = %0d (Expected = %0d)\n", label, expected_label);
    end
    endtask

    integer i;
    initial begin
        rst=1; p_wr_en=0; p_rd_en=0; p_wr_addr=0; p_wr_data=0; p_rd_addr=0;
        start=0; timesteps=0;

        repeat(4) @(negedge clk);
        rst=0;
        @(negedge clk);

        run_image(expected1, 0);
        run_image(expected2, 1); 
        run_image(expected3, 2); 

        $finish;
    end
endmodule
