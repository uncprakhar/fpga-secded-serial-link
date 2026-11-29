module edge_detector (
    input  wire clk, reset, level,
    output wire rising_pulse, falling_pulse
);
    reg prev;
    reg prevreset;
    always @(posedge clk) begin
        if (reset) begin
            prev <= 1'b0;
            prevreset <= 1'b1;
        end
        else begin
            prev <= level;
            prevreset <= 1'b0;
        end
    end
    assign rising_pulse = level & ~prev & ~prevreset;
    assign falling_pulse = ~level & prev & ~prevreset;
endmodule
