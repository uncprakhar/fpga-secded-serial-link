`timescale 1ns / 1ps

module digit_decoder(
    input [3:0] distance,
    output reg [6:0] cathod
    );
    always @(*) begin
    cathod = 7'b1111111;
    if (distance == 4'b1111) begin
        cathod = 7'b0111111;
    end
    else if (distance == 4'b1001) begin
        cathod = 7'b0010000;
    end
    else if (distance == 4'b1000) begin
        cathod = 7'b0000000;
    end
    else if (distance == 4'b0111) begin
        cathod = 7'b1111000;
    end
    else if (distance == 4'b0110) begin
        cathod = 7'b0000010;
    end
    else if (distance == 4'b0101) begin
        cathod = 7'b0010010;
    end
    else if (distance == 4'b0100) begin
        cathod = 7'b0011001;
    end
    else if (distance == 4'b0011) begin
        cathod = 7'b0110000;
    end
    else if (distance == 4'b0010) begin
        cathod = 7'b0100100;
    end
    else if (distance == 4'b0001) begin
        cathod = 7'b1111001;
    end
    else if (distance == 4'b0000) begin
        cathod = 7'b1000000;
    end
    end
endmodule
