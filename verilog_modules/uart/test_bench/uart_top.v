// uart_top.v 

module uart_top (
    input         clk,         // 100MHz 
    input         btnC,        // Center button as active-high reset
    input         RsRx,        // USB-UART RX pin from PC; connect in XDC
    
    output        RsTx,        // USB-UART TX pin to PC; connect in XDC
    output [7:0]  led          // Basys3 LEDs[7:0] to display received byte
);


localparam integer CLKS_PER_BIT = 868; 

wire        rx_dv;        
wire [7:0]  rx_byte;     
wire        tx_active;   
wire        tx_done;      

reg         tx_dv = 1'b0;  
reg  [7:0]  tx_byte = 8'b0;

wire rst = btnC;       

uart_rx #(
    .CLKS_PER_BIT(CLKS_PER_BIT)
) u_rx (
    .clk(clk),
    .rst(rst),
    .i_rx_serial(RsRx),    
    .o_rx_dv(rx_dv),      
    .o_rx_byte(rx_byte)   
);

uart_tx #(
    .CLKS_PER_BIT(CLKS_PER_BIT)
) u_tx (
    .clk(clk),
    .rst(rst),
    .i_tx_dv(tx_dv),       
    .i_tx_byte(tx_byte),  
    .o_tx_serial(RsTx),   
    .o_tx_active(tx_active), 
    .o_tx_done(tx_done)   
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        tx_dv   <= 1'b0;  
        tx_byte <= 8'b0;  
    end else begin
        tx_dv   <= 1'b0;  
        if (rx_dv == 1'b1) begin
            tx_byte <= rx_byte; // latch received byte to send back
            tx_dv   <= 1'b1;   // pulse tx_dv high for one clock to start TX
        end
    end
end

assign led = rx_byte; 

endmodule
