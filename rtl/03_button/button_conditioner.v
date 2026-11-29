`timescale 1ns / 1ps

module button_conditioner #(
    parameter integer STABLE_CYCLES = 1_000_000
)(
    input  wire clk, reset, button_in,
    output wire debounced_level,
    output wire press_pulse, release_pulse
);
    wire sync_sig;
    synchronizer sync (clk, reset, button_in, sync_sig);
    debouncer #(.STABLE_CYCLES(STABLE_CYCLES)) deb (clk, reset, sync_sig, debounced_level);
    edge_detector edgedet (clk, reset, debounced_level, press_pulse, release_pulse);
endmodule
