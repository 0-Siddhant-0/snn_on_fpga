// tb_uart.v - loopback test
`timescale 1ns / 1ps  

module tb_uart;
localparam integer CLKS_PER_BIT = 868;  
localparam integer CLK_PERIOD   = 10;   

// test signals
reg         clk = 0;     
reg         rst = 0;       
reg         tx_dv = 0;     
reg  [7:0]  tx_byte = 0;   
wire        tx_serial;    
wire        tx_active;    
wire        tx_done;    
wire        rx_dv;       
wire [7:0]  rx_byte;    

uart_tx #(
    .CLKS_PER_BIT(CLKS_PER_BIT)
) u_tx (
    .clk(clk),
    .rst(rst),
    .i_tx_dv(tx_dv),
    .i_tx_byte(tx_byte),
    .o_tx_serial(tx_serial),
    .o_tx_active(tx_active),
    .o_tx_done(tx_done)
);

uart_rx #(
    .CLKS_PER_BIT(CLKS_PER_BIT)
) u_rx (
    .clk(clk),
    .rst(rst),
    .i_rx_serial(tx_serial), 
    .o_rx_dv(rx_dv),
    .o_rx_byte(rx_byte)
);

always #(CLK_PERIOD/2) clk = ~clk;

initial begin
    $display("UART test...");
    rst = 1;   
    tx_dv = 0;
    tx_byte = 0;
    # (CLK_PERIOD * 10); 
    rst = 0;      
    $display("reset.");

    // test 1: byte 8'hA5
    tx_byte = 8'hA5;    
    tx_dv = 1;          
    # (CLK_PERIOD);    
    tx_dv = 0;      
    $display("sending 0xA5");
    @(posedge rx_dv);   
    if (rx_byte == 8'hA5) begin
        $display("passed: received 0x%h at time %t", rx_byte, $time);
    end else begin
        $display("failed: expected 0xA5, got 0x%h at time %t", rx_byte, $time);
    end

    # (CLK_PERIOD * CLKS_PER_BIT * 2);

    // test 2: byte 8'h5A
    tx_byte = 8'h5A;    
    tx_dv = 1;        
    # (CLK_PERIOD);     
    tx_dv = 0;        
    $display("sending 0x5A");

    @(posedge rx_dv);  
    if (rx_byte == 8'h5A) begin
        $display("passed: received 0x%h at time %t", rx_byte, $time);
    end else begin
        $display("failed: expected 0x5A, got 0x%h at time %t", rx_byte, $time);
    end

    $display("test over");
    $finish;
end

endmodule

