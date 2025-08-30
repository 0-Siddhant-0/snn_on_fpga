//uart_reciver (uart_rx.v)

module uart_rx #(
    parameter integer CLKS_PER_BIT = 868 // 100MHz / 115,200 baud rate, FPGA clock per UART bit time
)(
    input         clk,          // 100MHz for Basys3
    input         rst,          // active-high reset (sync or async per always block)
    input         i_rx_serial,  // raw async serial input (idle = 1, start=0, then 8 bits LSB-first, stop=1)
    
    output        o_rx_dv,      // data-valid pulse : 1 for one clock cycle when full byte is ready
    output [7:0]  o_rx_byte     // the recieved byte, stable when o_rx_dv = 1
);

// state encoding for FSM
localparam[2:0]
    s_IDLE         = 3'b000,
    s_rx_start_bit = 3'b001,
    s_rx_data_bit  = 3'b010,
    s_rx_stop_bit  = 3'b011;

// sync registers for i_rx_serial
reg r_rx_data_r = 1'b1; // stage 1 of sync : sample raw pin
reg r_rx_data   = 1'b1; // stage 2 of sync : stable, time-aligned signal

// working reg
reg [15:0]  r_clock_count   = 16'b0;    // counts FPGA clock cycles
reg [2:0]   r_rx_bit_index  = 3'b0;     // databit to sample (0...7)
reg [7:0]   r_rx_byte       = 8'b0;     // shift reg for the recived byte
reg         r_rx_dv         = 1'b0;     // data-valid flag
reg [2:0]   r_SM_main       = s_IDLE;   // state of FSM

// 2-flip-flop sync for the async rx_line.... computer clock != FPGA clock
always @(posedge clk) begin
    if (rst) begin
        r_rx_data_r <= 1'b1;
        r_rx_data   <= 1'b1;
    end else begin
        r_rx_data_r <= i_rx_serial;
        r_rx_data   <= r_rx_data_r;
    end
end

// main uart rx fsm
always @(posedge clk) begin
    if (rst) begin
        r_clock_count  <= 16'b0;
        r_rx_bit_index <= 3'b0;
        r_rx_byte      <= 8'b0;
        r_rx_dv        <= 1'b0;
        r_SM_main      <= s_IDLE;
    end else begin
        // de-assert dv by default, it will be pulsed high for one cycle on a valid byte
        r_rx_dv <= 1'b0;

        case (r_SM_main)
            // state 1 : s_idle .. line should be high; wait for it to go low(start)
            s_IDLE: begin
                r_clock_count  <= 16'b0;
                r_rx_bit_index <= 3'b0;
                
                if (r_rx_data == 1'b0) begin // detect a low level -> potential start bit
                    r_SM_main <= s_rx_start_bit;
                end else begin
                    r_SM_main <= s_IDLE;
                end
            end
            
            // state 2 : s_rx_start_bit : confirm a valid start bit by sampling the mid-bit
            s_rx_start_bit: begin
                if (r_clock_count == (CLKS_PER_BIT - 1) / 2) begin
                    // at the middle-start-bit :: check that the line is still low
                    if (r_rx_data == 1'b0) begin
                        r_clock_count <= 16'b0;
                        r_SM_main     <= s_rx_data_bit;
                    end else begin
                        r_SM_main <= s_IDLE; // not low at mid-bit -> noise/glitch -> abandon
                    end
                end else begin
                    r_clock_count <= r_clock_count + 1;
                    r_SM_main     <= s_rx_start_bit;
                end
            end
            
            // state 3 : sample 8 data bits, LSB-first, 1 sample per bit time
            s_rx_data_bit: begin
                if (r_clock_count < (CLKS_PER_BIT - 1)) begin
                    r_clock_count <= r_clock_count + 1;
                    r_SM_main     <= s_rx_data_bit;
                end else begin
                    r_clock_count <= 16'b0;
                    r_rx_byte[r_rx_bit_index] <= r_rx_data;
                    
                    if (r_rx_bit_index < 3'd7) begin
                        r_rx_bit_index <= r_rx_bit_index + 1;
                        r_SM_main      <= s_rx_data_bit;
                    end else begin
                        r_rx_bit_index <= 3'd0;
                        r_SM_main      <= s_rx_stop_bit;
                    end
                end
            end
            
            // state 4 : wait one bit time; stop bit should be high
            s_rx_stop_bit: begin
                if (r_clock_count < (CLKS_PER_BIT - 1)) begin
                    r_clock_count <= r_clock_count + 1;
                    r_SM_main     <= s_rx_stop_bit;
                end else begin
                    // check for a valid stop bit (must be high)
                    if (r_rx_data == 1'b1) begin
                        r_rx_dv <= 1'b1; // valid byte received, pulse dv
                    end
                    // return to idle immediately to be ready for the next frame
                    r_SM_main <= s_IDLE;
                end
            end
            
            // default case
            default: begin
                r_SM_main <= s_IDLE;
            end
        endcase
    end
end

// map internal reg -> outputs
assign o_rx_dv   = r_rx_dv;
assign o_rx_byte = r_rx_byte;

endmodule
