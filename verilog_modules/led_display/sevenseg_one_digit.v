// sevenseg_one_digit.v

module sevenseg_one_digit #(
    parameter DIGIT_INDEX = 0  
)(
    input  wire       enable,   // 1 = show, 0 = blank
    input  wire [3:0] val,
    output wire [6:0] seg,      
    output reg  [3:0] an,       
    output wire       dp        
);
    // segment pattern
    hex7seg_basys3 u_dec (.val(val), .seg(seg));

    always @* begin
        an = 4'b1111;           
        if (enable) an[DIGIT_INDEX] = 1'b0; 
    end

    assign dp = 1'b1; 
endmodule
