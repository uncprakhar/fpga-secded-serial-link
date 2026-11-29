`timescale 1ns / 1ps

// hex digit to 7-seg pattern, active low, bit order gfedcba
// dash = 1 shows just the middle segment
module sevenseg_hex (
    input  wire [3:0] hexdigit,
    input  wire       dash,
    output reg  [6:0] cathode
);
    always @(*) begin
        if (dash)
            cathode = 7'b0111111;
        else begin
            case (hexdigit)
                4'h0: cathode = 7'b1000000;
                4'h1: cathode = 7'b1111001;
                4'h2: cathode = 7'b0100100;
                4'h3: cathode = 7'b0110000;
                4'h4: cathode = 7'b0011001;
                4'h5: cathode = 7'b0010010;
                4'h6: cathode = 7'b0000010;
                4'h7: cathode = 7'b1111000;
                4'h8: cathode = 7'b0000000;
                4'h9: cathode = 7'b0010000;
                4'hA: cathode = 7'b0001000;
                4'hB: cathode = 7'b0000011;
                4'hC: cathode = 7'b1000110;
                4'hD: cathode = 7'b0100001;
                4'hE: cathode = 7'b0000110;
                4'hF: cathode = 7'b0001110;
            endcase
        end
    end
endmodule
