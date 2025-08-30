// master_top.v
// uart_rx → u_core (SNN inference) → uart_tx + display_on_LED_seg
// - host protocol (RX): 0xAA (start) -> timesteps[15:8] -> timesteps[7:0] -> 49 pixel bytes
// - snn core run: when all 49 pixels have been loaded, 'start' is pulsed and the SNN runs for 'timesteps'
// - host protocol (TX): 0xCC -> 10 count bytes (class spike counts) -> {4'b0,label} -> 0xDD

module master_top #(
    //snn parameters
    parameter integer num_pixels     = 49,
    parameter integer num_l1_neurons = 20,
    parameter integer num_l2_neurons = 10,
    parameter integer cnt_width      = 8,
    //uart baud rate
    parameter integer CLKS_PER_BIT   = 868,
    //100Mhz clock
    parameter integer CLK_HZ         = 100_000_000
)(
    input  wire clk,
    input  wire rst,
    input  wire i_rx_serial,
    output wire o_tx_serial,

    input  wire i_single_mode,

    output wire [6:0] seg, 
    output wire [3:0] an,  
    output wire       dp    
);

//uart_rx 
//rx_dv pulses for one clk when rx_byte is valid
wire        rx_dv;
wire [7:0]  rx_byte;
uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (
    .clk(clk), .rst(rst),
    .i_rx_serial(i_rx_serial),
    .o_rx_dv(rx_dv),
    .o_rx_byte(rx_byte)
);

//uart_tx
//raise tx_dv for 1 clk with tx_byte when the TX is idle

reg        tx_dv   = 1'b0;
reg [7:0]  tx_byte = 8'b0;
wire       tx_active;
wire       tx_done;
uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (
    .clk(clk), .rst(rst),
    .i_tx_dv(tx_dv),
    .i_tx_byte(tx_byte),
    .o_tx_serial(o_tx_serial),
    .o_tx_active(tx_active),
    .o_tx_done(tx_done)
);

//snn_core 
reg         pix_wr_en   = 1'b0;
reg  [5:0]  pix_wr_addr = 6'b0;
reg  [7:0]  pix_wr_data = 8'b0;
reg         pix_rd_en   = 1'b0;
reg  [5:0]  pix_rd_addr = 6'b0;
wire [8:0]  pix_rd_q;
reg         start       = 1'b0;   // 1-cycle pulse -> begin run
reg  [15:0] timesteps   = 16'b0;  // timesteps 
wire        busy;                 
wire        done;                 // 1-cycle pulse -> end of run
wire [num_l2_neurons*cnt_width-1:0] counts_bus; 
wire [3:0]  label;                

snn_core_top #(
    .num_pixels(num_pixels),
    .num_l1_neurons(num_l1_neurons),
    .num_l2_neurons(num_l2_neurons),
    .cnt_width(cnt_width)
) u_core (
    .clk(clk), .rst(rst),
    .i_pix_wr_en(pix_wr_en), .i_pix_wr_addr(pix_wr_addr), .i_pix_wr_data(pix_wr_data),
    .i_pix_rd_en(pix_rd_en), .i_pix_rd_addr(pix_rd_addr), .o_pix_rd_q(pix_rd_q),
    .i_start(start), .i_timesteps(timesteps),
    .o_busy(busy), .o_done(done),
    .o_counts_bus(counts_bus), .o_label(label)
);

wire [7:0] count_bytes [0:9];
genvar gi;
generate
    for (gi = 0; gi < 10; gi = gi + 1) begin : gen_counts
        assign count_bytes[gi] = counts_bus[(gi * cnt_width) +: cnt_width];
    end
endgenerate

//recieve & load
reg        receiving = 1'b0;  
reg [5:0]  recv_idx  = 6'b0;  
reg [15:0] temp_ts   = 16'b0; 
reg [7:0]  temp_pixels [0:48]; 
reg        load_active = 1'b0; 
reg [5:0]  load_idx    = 6'b0; // address/loop for the 49 pixel writes

always @(posedge clk) begin
    if (rst) begin
        //sync rst 
        receiving   <= 1'b0;
        recv_idx    <= 6'b0;
        load_active <= 1'b0;
        load_idx    <= 6'b0;
        pix_wr_en   <= 1'b0;
        start       <= 1'b0;
        timesteps   <= 16'b0;
    end else begin
        pix_wr_en <= 1'b0;
        start     <= 1'b0;

        if (rx_dv && !receiving && !busy && !load_active) begin
            if (rx_byte == 8'hAA) begin
                receiving <= 1'b1;
                recv_idx  <= 6'b0;
            end
        end else if (receiving && rx_dv) begin
            //byte stream: [0]=MSB, [1]=LSB, [2..50]=49 pixels
            if (recv_idx == 0) begin
                temp_ts[15:8] <= rx_byte; recv_idx <= recv_idx + 1;
            end else if (recv_idx == 1) begin
                temp_ts[7:0]  <= rx_byte; recv_idx <= recv_idx + 1;
            end else if (recv_idx < 51) begin // 2 + 49 = 51
                temp_pixels[recv_idx - 2] <= rx_byte; recv_idx <= recv_idx + 1;
            end

            if (recv_idx == 50) begin
                receiving   <= 1'b0;
                load_active <= 1'b1;
                load_idx    <= 6'b0;
                timesteps   <= temp_ts;
            end
        end

        if (load_active) begin
            pix_wr_en   <= 1'b1;
            pix_wr_addr <= load_idx;
            pix_wr_data <= temp_pixels[load_idx];
            if (load_idx == 48) begin
                load_active <= 1'b0; 
                start       <= 1'b1; // start core for n timesteps
            end else begin
                load_idx <= load_idx + 1;
            end
        end
    end
end

//transmit results 
//frame : 0xCC, count[0]..count[9], {4'b0,label}, 0xDD

reg        tx_trigger = 1'b0;  
reg [3:0]  tx_idx     = 4'b0;  
reg        prev_tx_done = 1'b0;

always @(posedge clk) prev_tx_done <= tx_done;
wire tx_done_pos = tx_done & ~prev_tx_done;

always @(posedge clk) begin
    if (rst) begin
        tx_trigger <= 1'b0;
        tx_idx     <= 4'b0;
        tx_dv      <= 1'b0;
    end else begin
        tx_dv <= 1'b0; 

        if (done && !tx_trigger && !busy) begin
            tx_trigger <= 1'b1; tx_idx <= 4'b0;
        end else if (tx_trigger) begin
            //byte 0 (header 0xCC): wait for TX to be idle, then start
            if (tx_idx == 0 && !tx_active) begin
                tx_byte <= 8'hCC; tx_dv <= 1'b1; tx_idx <= 4'd1;
            end else if (tx_done_pos) begin
                //after each byte completes -> queue next one
                if (tx_idx <= 10) begin
                    //10 count bytes
                    tx_byte <= count_bytes[tx_idx - 1]; tx_dv <= 1'b1; tx_idx <= tx_idx + 1;
                end else if (tx_idx == 11) begin
                    //label padded to 8-bit
                    tx_byte <= {4'b0, label}; tx_dv <= 1'b1; tx_idx <= tx_idx + 1;
                end else if (tx_idx == 12) begin
                    //trailer(end_byte) 0xDD
                    tx_byte <= 8'hDD; tx_dv <= 1'b1; tx_idx <= tx_idx + 1;
                end else if (tx_idx == 13) begin
                    //sequence complete
                    tx_trigger <= 1'b0;
                end
            end
        end
    end
end

//display 
reg [3:0] label_latched = 4'd0;
always @(posedge clk) begin
    if (rst) label_latched <= 4'd0;
    else begin
        if (i_single_mode && done) label_latched <= label; 
        if (!i_single_mode)        label_latched <= 4'd0;  
    end
end

sevenseg_one_digit #(.DIGIT_INDEX(0)) u7 (
    .enable(i_single_mode),
    .val(label_latched),
    .seg(seg),
    .an(an),
    .dp(dp)
);

endmodule
