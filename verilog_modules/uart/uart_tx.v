// uart_transmitter (uart_tx.v)
// concept and techniques match with uart_rx!
// tx starts transmitting when pulse i_tx_dv high for one clock (it latches i_tx_byte internally)
// drives o_tx_serial idle-high when not active

module uart_tx #(
    parameter integer CLKS_PER_BIT = 868
)(
    input   clk,              
    input   rst,                
    input   i_tx_dv,          
    input  [7:0] i_tx_byte,   
    
    output  o_tx_serial,      
    output  o_tx_active,      
    output  o_tx_done         
);

localparam [2:0]
    s_IDLE = 3'b000,            // 3 bit binary 000 (waiting for i_tx_dv trigger)
    s_tx_start_bit = 3'b001,    // 001 (drive start bit low for one bit time)
    s_tx_data_bits = 3'b010,    // 010 (shift out 8 data bits LSB-first)
    s_tx_stop_bit = 3'b011,     // 011 (drive stop bit high for one bit time)
    s_cleanup = 3'b100;         // 100 (pulse done, return to IDLE)

// Working regs
reg [15:0]   r_clock_count   =   16'b0;      
reg [2:0]    r_tx_bit_index  =   3'b0;       
reg [7:0]    r_tx_byte       =   8'b0;       
reg          r_tx_serial     =   1'b1;       
reg          r_tx_active     =   1'b0;       
reg          r_tx_done       =   1'b0;       
reg [2:0]    r_SM_main       =   s_IDLE;     

always @(posedge clk) begin
    if (rst) begin
        r_clock_count  <= 16'b0;     
        r_tx_bit_index <= 3'b0;      
        r_tx_byte      <= 8'b0;     
        r_tx_serial    <= 1'b1;      
        r_tx_active    <= 1'b0;      
        r_tx_done      <= 1'b0;     
        r_SM_main      <= s_IDLE;   
    end else begin
        case (r_SM_main)

            s_IDLE: begin
                r_tx_serial    <= 1'b1;      
                r_tx_done      <= 1'b0;      
                r_clock_count  <= 16'b0;    
                r_tx_bit_index <= 3'b0;     

                if (i_tx_dv == 1'b1) begin  
                    r_tx_byte   <= i_tx_byte;
                    r_tx_active <= 1'b1;    
                    r_SM_main   <= s_tx_start_bit;
                end else begin
                    r_SM_main   <= s_IDLE;    
                end
            end

            s_tx_start_bit: begin
                r_tx_serial    <= 1'b0;      

                if (r_clock_count < (CLKS_PER_BIT - 1)) begin
                    r_clock_count <= r_clock_count + 16'd1; 
                    r_SM_main     <= s_tx_start_bit;      
                end else begin
                    r_clock_count <= 16'b0;     
                    r_SM_main     <= s_tx_data_bits; 
                end
            end


            s_tx_data_bits: begin
                r_tx_serial    <= r_tx_byte[r_tx_bit_index]; 

                if (r_clock_count < (CLKS_PER_BIT - 1)) begin
                    r_clock_count <= r_clock_count + 16'd1; 
                    r_SM_main     <= s_tx_data_bits;     
                end else begin
                    r_clock_count <= 16'b0;   
                    if (r_tx_bit_index < 3'd7) begin
                        r_tx_bit_index <= r_tx_bit_index + 3'd1;
                        r_SM_main      <= s_tx_data_bits;  
                    end else begin
                        r_tx_bit_index <= 3'b0;   
                        r_SM_main      <= s_tx_stop_bit;
                    end
                end
            end

            s_tx_stop_bit: begin
                r_tx_serial    <= 1'b1;    

                if (r_clock_count < (CLKS_PER_BIT - 1)) begin
                    r_clock_count <= r_clock_count + 16'd1; 
                    r_SM_main     <= s_tx_stop_bit;    
                end else begin
                    r_clock_count <= 16'b0;
                    r_tx_active   <= 1'b0;      
                    r_SM_main     <= s_cleanup;
                end
            end

            s_cleanup: begin
                r_tx_done <= 1'b1;   
                r_SM_main <= s_IDLE;   
            end

            default: begin
                r_SM_main <= s_IDLE;  
            end
        endcase
    end
end

// Map internal regs -> outputs
assign o_tx_serial = r_tx_serial;   
assign o_tx_active = r_tx_active;  
assign o_tx_done   = r_tx_done;    

endmodule
