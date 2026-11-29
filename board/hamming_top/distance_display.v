`timescale 1ns / 1ps

module distance_display(
    input clk,
    input [3:0] distance,
    output reg [3:0] anod,
    output [6:0] cathodes
);
    reg [16:0] cnt = 0;
    reg [1:0] displayind = 0;
    always @(posedge clk) begin
        cnt <= cnt + 1;
        if (cnt == 17'd99999) begin
            cnt <= 0;
            displayind <= (displayind == 2'd3) ? 2'd0 : displayind + 1;
        end
    end
    wire [6:0] cathod;
    digit_decoder decoder(
        .distance((displayind == 2'b00) ? distance : (displayind == 2'b01) ? 4'b0000 : (displayind == 2'b10) ? 4'b1111 : 4'b1111),
        .cathod(cathod)
    );
    assign cathodes = cathod;
    always @(*) begin
        anod[0] = ~(displayind == 2'b00);
        anod[1] = ~(displayind == 2'b01);
        anod[2] = ~(displayind == 2'b10);
        anod[3] = ~(displayind == 2'b11);
    end
endmodule
