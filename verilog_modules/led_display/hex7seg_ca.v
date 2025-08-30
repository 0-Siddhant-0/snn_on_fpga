// hex7seg_basys3.v
// Basys3 7-seg decoder: seg[0]=CA(a), seg[1]=CB(b), ..., seg[6]=CG(g) ; active-LOW

module hex7seg_basys3 #(
    parameter FLIP_VERT = 0  // 0=normal, 1=swap (a<->d, b<->e, c<->f)
)(
    input  wire [3:0] val,
    output wire [6:0] seg  
);
    reg a,b,c,d,e,f,g;

    always @* begin
        a=0; b=0; c=0; d=0; e=0; f=0; g=0;
        case (val)
            4'h0: begin a=1;b=1;c=1;d=1;e=1;f=1;g=0; end
            4'h1: begin a=0;b=1;c=1;d=0;e=0;f=0;g=0; end
            4'h2: begin a=1;b=1;c=0;d=1;e=1;f=0;g=1; end
            4'h3: begin a=1;b=1;c=1;d=1;e=0;f=0;g=1; end
            4'h4: begin a=0;b=1;c=1;d=0;e=0;f=1;g=1; end
            4'h5: begin a=1;b=0;c=1;d=1;e=0;f=1;g=1; end
            4'h6: begin a=1;b=0;c=1;d=1;e=1;f=1;g=1; end
            4'h7: begin a=1;b=1;c=1;d=0;e=0;f=0;g=0; end
            4'h8: begin a=1;b=1;c=1;d=1;e=1;f=1;g=1; end
            4'h9: begin a=1;b=1;c=1;d=1;e=0;f=1;g=1; end
            4'hA: begin a=1;b=1;c=1;d=0;e=1;f=1;g=1; end
            4'hB: begin a=0;b=0;c=1;d=1;e=1;f=1;g=1; end // 'b'
            4'hC: begin a=1;b=0;c=0;d=1;e=1;f=1;g=0; end // 'C'
            4'hD: begin a=0;b=1;c=1;d=1;e=1;f=0;g=1; end // 'd'
            4'hE: begin a=1;b=0;c=0;d=1;e=1;f=1;g=1; end // 'E'
            4'hF: begin a=1;b=0;c=0;d=0;e=1;f=1;g=1; end // 'F'
            default: begin a=0;b=0;c=0;d=0;e=0;f=0;g=0; end
        endcase
    end

    wire af = FLIP_VERT ? d : a;
    wire bf = FLIP_VERT ? e : b;
    wire cf = FLIP_VERT ? f : c;
    wire df = FLIP_VERT ? a : d;
    wire ef = FLIP_VERT ? b : e;
    wire ff = FLIP_VERT ? c : f;
    wire gf = g;

    // active-LOW outputs: 0=ON, 1=OFF
    assign seg = { ~gf, ~ff, ~ef, ~df, ~cf, ~bf, ~af }; // [6]=CG ... [0]=CA
endmodule
