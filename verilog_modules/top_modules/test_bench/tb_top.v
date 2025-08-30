// tb_master_top.v

`timescale 1ns/1ps

module tb_master_top;
    localparam integer CLKS_PER_BIT     = 868;
    localparam integer num_pixels       = 49;
    localparam integer num_l1_neurons   = 20;
    localparam integer num_l2_neurons   = 10;
    localparam integer cnt_width        = 8;

    reg clk = 1'b0;
    always #5 clk = ~clk; // 100 MHz
    reg rst;

    wire i_rx_serial; 
    wire o_tx_serial;

    master_top #(
        .num_pixels(num_pixels),
        .num_l1_neurons(num_l1_neurons),
        .num_l2_neurons(num_l2_neurons),
        .cnt_width(cnt_width),
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) u_dut (
        .clk(clk), .rst(rst),
        .i_rx_serial(i_rx_serial),
        .o_tx_serial(o_tx_serial)
    );

    reg        test_tx_dv   = 1'b0;
    reg [7:0]  test_tx_byte = 8'b0;
    wire       test_tx_serial;
    wire       test_tx_active;
    wire       test_tx_done;
    uart_tx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) u_test_tx (
        .clk(clk), .rst(rst),
        .i_tx_dv(test_tx_dv),
        .i_tx_byte(test_tx_byte),
        .o_tx_serial(test_tx_serial),
        .o_tx_active(test_tx_active),
        .o_tx_done(test_tx_done)
    );
    assign i_rx_serial = test_tx_serial; 

    wire       test_rx_dv;
    wire [7:0] test_rx_byte;
    uart_rx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) u_test_rx (
        .clk(clk), .rst(rst),
        .i_rx_serial(o_tx_serial),
        .o_rx_dv(test_rx_dv),
        .o_rx_byte(test_rx_byte)
    );

    task send_byte(input [7:0] val);
    begin
        @(negedge clk);
        test_tx_byte = val;
        test_tx_dv   = 1'b1;
        @(negedge clk);
        test_tx_dv   = 1'b0;
        wait(test_tx_done == 1'b1); 
        @(negedge clk); 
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
    localparam integer TIMEOUT_CYCLES    = 10000000; 

    task run_image(input [3:0] expected_label, input integer which);
        integer k, i;
        integer timeout;
        reg [15:0] ts = timesteps_per_img;
        reg [7:0]  recv_counts [0:9];
        reg [3:0]  recv_label;
    begin
        $display("Sending image #%0d via UART...", which+1);
        send_byte(8'hAA);
        send_byte(ts[15:8]);
        send_byte(ts[7:0]);
        case (which)
            0: for (k=0; k<49; k=k+1) send_byte(img1[k]);
            1: for (k=0; k<49; k=k+1) send_byte(img2[k]);
            2: for (k=0; k<49; k=k+1) send_byte(img3[k]);
            default: ;
        endcase

        $display("Waiting for results...");
        timeout = 0;
        fork
            begin
                do begin
                    @(posedge clk);
                    timeout = timeout + 1;
                end while (!(test_rx_dv && test_rx_byte == 8'hCC) && timeout < TIMEOUT_CYCLES);
                if (timeout >= TIMEOUT_CYCLES) begin
                    $display("Timeout waiting for start byte 0xCC");
                end

                for (i = 0; i < 10; i = i + 1) begin
                    timeout = 0;
                    do begin
                        @(posedge clk);
                        timeout = timeout + 1;
                    end while (!test_rx_dv && timeout < TIMEOUT_CYCLES);
                    if (timeout >= TIMEOUT_CYCLES) begin
                        $display("Timeout waiting for count byte %0d", i);
                    end
                    recv_counts[i] = test_rx_byte;
                end

                timeout = 0;
                do begin
                    @(posedge clk);
                    timeout = timeout + 1;
                end while (!test_rx_dv && timeout < TIMEOUT_CYCLES);
                if (timeout >= TIMEOUT_CYCLES) begin
                    $display("Timeout waiting for label byte");
                end
                recv_label = test_rx_byte[3:0];

                timeout = 0;
                do begin
                    @(posedge clk);
                    timeout = timeout + 1;
                end while (!test_rx_dv && timeout < TIMEOUT_CYCLES);
                if (timeout >= TIMEOUT_CYCLES) begin
                    $display("Timeout waiting for end byte");
                end
                if (test_rx_byte != 8'hDD) begin
                    $display("Error: Expected end 0xDD, got 0x%h", test_rx_byte);
                end
            end
        join

        $display("=== IMAGE #%0d (T=%0d) ===", which+1, timesteps_per_img);
        $display("Counts[0..9] = %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
                 recv_counts[0], recv_counts[1], recv_counts[2], recv_counts[3], recv_counts[4],
                 recv_counts[5], recv_counts[6], recv_counts[7], recv_counts[8], recv_counts[9]);
        $display("Pred Label = %0d (Expected = %0d)\n", recv_label, expected_label);
    end
    endtask

    initial begin
        rst = 1;
        repeat(4) @(negedge clk);
        rst = 0;
        @(negedge clk);

        run_image(expected1, 0);  
        run_image(expected2, 1);  
        run_image(expected3, 2); 

        $finish;
    end
endmodule
