`timescale 1ns / 1ps

module tb_core #(
    parameter integer CPT = 4
) (
    output reg        finished,
    output reg [31:0] nerr,
    output reg        clk, reset, start,
    output reg  [3:0] command,
    output reg  [7:0] error_mask,
    output wire       bit_tick, serial_out, busy, done,
    output wire [7:0] encoded_word, channel_word,
    output wire [3:0] error_weight,
    output wire [7:0] difference,
    output wire       equal, within_threshold
);

    tick_generator #(.CYCLES_PER_TICK(CPT)) tg (
        .clk(clk), .reset(reset), .tick(bit_tick)
    );

    protected_transmitter dut (
        .clk(clk), .reset(reset), .bit_tick(bit_tick), .start(start),
        .command(command), .error_mask(error_mask),
        .serial_out(serial_out), .busy(busy), .done(done),
        .encoded_word(encoded_word), .channel_word(channel_word),
        .error_weight(error_weight)
    );
    assign difference = dut.tempdiff;
    assign equal = dut.tempeq;
    assign within_threshold = dut.tempwt;

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer errors     = 0;
    integer done_count = 0;
    integer tick_total = 0;
    integer tick_n     = 0;
    integer frames     = 0;
    integer i, dc, t0;
    reg     prev_done  = 1'b0;

    function [7:0] ref_enc;
        input [3:0] d;
        reg p1, p2, p4, p0;
        begin
            p1 = d[3] ^ d[2] ^ d[0];
            p2 = d[3] ^ d[1] ^ d[0];
            p4 = d[2] ^ d[1] ^ d[0];
            p0 = d[3] ^ d[2] ^ d[1];
            ref_enc = {p0, d[0], d[1], d[2], p4, d[3], p2, p1};
        end
    endfunction

    function [3:0] popcount;
        input [7:0] x;
        integer j;
        begin
            popcount = 0;
            for (j = 0; j < 8; j = j + 1)
                popcount = popcount + x[j];
        end
    endfunction

    task chk;
        input ok;
        input [8*40:1] msg;
        begin
            if (!ok) begin
                $display("FAIL [CPT=%0d] %0s @ %0t ns: serial_out=%b busy=%b done=%b",
                         CPT, msg, $time, serial_out, busy, done);
                errors = errors + 1;
            end
        end
    endtask

    reg tt, rr, so_b;
    always @(posedge clk) begin
        tt   = bit_tick;
        rr   = reset;
        so_b = serial_out;

        if (rr)
            tick_n = 0;
        else begin
            tick_n = tick_n + 1;
            if (tt !== ((tick_n % CPT) == 0)) begin
                $display("FAIL [CPT=%0d] tick wrong at edge %0d after reset (@ %0t ns)",
                         CPT, tick_n, $time);
                errors = errors + 1;
            end
            if (tt === 1'b1) tick_total = tick_total + 1;
        end

        #1;
        if (!rr && tt !== 1'b1 && serial_out !== so_b) begin
            $display("FAIL [CPT=%0d] serial_out changed at a non-tick edge @ %0t ns", CPT, $time);
            errors = errors + 1;
        end
        if (rr && (serial_out !== 1'b1 || busy !== 1'b0 || done !== 1'b0)) begin
            $display("FAIL [CPT=%0d] not idle after reset edge @ %0t ns", CPT, $time);
            errors = errors + 1;
        end
        if (done === 1'b1) begin
            done_count = done_count + 1;
            if (busy !== 1'b0) begin
                $display("FAIL [CPT=%0d] busy=1 while done=1 @ %0t ns", CPT, $time);
                errors = errors + 1;
            end
            if (prev_done === 1'b1) begin
                $display("FAIL [CPT=%0d] done longer than one cycle @ %0t ns", CPT, $time);
                errors = errors + 1;
            end
        end
        prev_done = done;
    end

    task next_tick_edge;
        reg t;
        begin
            t = 1'b0;
            while (t !== 1'b1) begin
                @(posedge clk);
                t = bit_tick;
                #1;
                if (t !== 1'b1 && busy !== 1'b1) chk(1'b0, "busy dropped inside frame");
            end
        end
    endtask

    task send_frame;
        input [3:0] cmd;
        input [7:0] mask;
        input [1:0] align;
        input       scramble;
        input       xstart;
        reg   [7:0] w;
        integer     b;
        begin
            w = ref_enc(cmd) ^ mask;

            if (align == 2'd1) begin
                @(negedge clk);
                while (bit_tick !== 1'b1) @(negedge clk);
            end
            else if (align == 2'd2) begin
                @(negedge clk);
                while (bit_tick !== 1'b0) @(negedge clk);
            end
            else
                @(negedge clk);

            command    = cmd;
            error_mask = mask;
            start      = 1'b1;
            #1;
            chk(encoded_word === ref_enc(cmd),     "encoded_word wrong");
            chk(channel_word === w,                "channel_word wrong");
            chk(error_weight === popcount(mask),   "error_weight wrong");

            @(posedge clk); #1;
            chk(busy === 1'b1 && serial_out === 1'b1 && done === 1'b0, "start not accepted");
            @(negedge clk);
            start = 1'b0;

            next_tick_edge;
            chk(serial_out === 1'b0, "start bit missing at edge k");

            if (scramble) begin
                @(negedge clk);
                command    = ~cmd;
                error_mask = ~mask;
            end

            next_tick_edge;
            chk(serial_out === w[0], "data bit 0 wrong");

            for (b = 1; b < 8; b = b + 1) begin
                if (xstart && b == 3) begin
                    @(negedge clk);
                    start   = 1'b1;
                    command = cmd + 4'd1;
                    @(negedge clk);
                    start   = 1'b0;
                end
                next_tick_edge;
                chk(serial_out === w[b] && busy === 1'b1, "data bit wrong");
            end

            next_tick_edge;
            chk(serial_out === 1'b1 && busy === 1'b1 && done === 1'b0, "stop bit wrong");

            next_tick_edge;
            chk(busy === 1'b0 && done === 1'b1 && serial_out === 1'b1, "frame end wrong");

            frames = frames + 1;
        end
    endtask

    task reset_during;
        input integer where;
        begin
            @(negedge clk);
            while (bit_tick !== 1'b0) @(negedge clk);
            command    = 4'h7;
            error_mask = 8'h00;
            start      = 1'b1;
            @(negedge clk);
            start      = 1'b0;

            next_tick_edge;
            if (where >= 1) repeat (4) next_tick_edge;
            if (where == 2) repeat (5) next_tick_edge;

            @(negedge clk);
            reset = 1'b1;
            dc    = done_count;
            @(posedge clk); #1;
            chk(serial_out === 1'b1 && busy === 1'b0 && done === 1'b0, "not idle right after reset");
            @(negedge clk);
            reset = 1'b0;

            repeat (12 * CPT) begin
                @(posedge clk); #1;
                chk(serial_out === 1'b1 && busy === 1'b0 && done === 1'b0, "line not idle after reset");
            end
            chk(done_count == dc, "done pulse after abandoned frame");
        end
    endtask

    initial begin
        finished   = 1'b0;
        nerr       = 0;
        reset      = 1'b1;
        start      = 1'b0;
        command    = 4'h0;
        error_mask = 8'h00;

        repeat (3) @(posedge clk);
        #1;
        chk(serial_out === 1'b1 && busy === 1'b0 && done === 1'b0, "R1 reset state");

        @(negedge clk);
        reset = 1'b0;
        t0    = tick_total;
        repeat (3 * CPT) begin
            @(posedge clk); #1;
            chk(serial_out === 1'b1 && busy === 1'b0 && done === 1'b0, "R2 idle line");
        end
        chk(tick_total - t0 == 3, "R2 wrong number of ticks");

        for (i = 0; i < 16; i = i + 1)
            send_frame(i[3:0], 8'h00, (i % 2) ? 2'd1 : 2'd2, 1'b0, 1'b0);

        send_frame(4'hA, 8'h00, 2'd2, 1'b0, 1'b0);
        send_frame(4'hA, 8'h10, 2'd1, 1'b0, 1'b0);
        send_frame(4'hA, 8'h81, 2'd2, 1'b0, 1'b0);

        send_frame(4'h5, 8'h02, 2'd2, 1'b1, 1'b0);

        send_frame(4'h3, 8'h00, 2'd2, 1'b0, 1'b1);
        repeat (3 * CPT) begin
            @(posedge clk); #1;
            chk(busy === 1'b0 && serial_out === 1'b1, "R7 start while busy was queued");
        end
        send_frame(4'h9, 8'h00, 2'd2, 1'b0, 1'b0);
        chk(done === 1'b1, "R7 not in done cycle");
        send_frame(4'hC, 8'h04, 2'd0, 1'b0, 1'b0);

        reset_during(0);
        reset_during(1);
        reset_during(2);

        send_frame(4'hF, 8'h00, 2'd1, 1'b0, 1'b0);

        repeat (2) @(posedge clk);
        #1;
        chk(done_count == frames, "R8 done count mismatch");

        if (errors == 0)
            $display("CPT=%0d: all checks passed (%0d frames, %0d done pulses)",
                     CPT, frames, done_count);
        else
            $display("CPT=%0d: %0d error(s)", CPT, errors);

        nerr     = errors;
        finished = 1'b1;
    end
endmodule

module tb_protected_transmitter;
    wire        f4;
    wire [31:0] e4;
    wire        clk_4, reset_4, start_4, bit_tick_4;
    wire [3:0]  command_4;
    wire [7:0]  error_mask_4;
    wire [7:0]  encoded_word_4, channel_word_4, difference_4;
    wire [3:0]  error_weight_4;
    wire        equal_4, within_threshold_4;
    wire        serial_out_4, busy_4, done_4;

    wire        f2;
    wire [31:0] e2;
    wire        clk_2, reset_2, start_2, bit_tick_2;
    wire [3:0]  command_2;
    wire [7:0]  error_mask_2;
    wire [7:0]  encoded_word_2, channel_word_2, difference_2;
    wire [3:0]  error_weight_2;
    wire        equal_2, within_threshold_2;
    wire        serial_out_2, busy_2, done_2;

    wire        f7;
    wire [31:0] e7;
    wire        clk_7, reset_7, start_7, bit_tick_7;
    wire [3:0]  command_7;
    wire [7:0]  error_mask_7;
    wire [7:0]  encoded_word_7, channel_word_7, difference_7;
    wire [3:0]  error_weight_7;
    wire        equal_7, within_threshold_7;
    wire        serial_out_7, busy_7, done_7;

    reg         all_done = 1'b0;

    tb_core #(.CPT(4)) run_cpt4 (
        .finished(f4), .nerr(e4),
        .clk(clk_4), .reset(reset_4), .start(start_4),
        .command(command_4), .error_mask(error_mask_4),
        .bit_tick(bit_tick_4), .serial_out(serial_out_4), .busy(busy_4), .done(done_4),
        .encoded_word(encoded_word_4), .channel_word(channel_word_4),
        .error_weight(error_weight_4), .difference(difference_4),
        .equal(equal_4), .within_threshold(within_threshold_4)
    );

    tb_core #(.CPT(2)) run_cpt2 (
        .finished(f2), .nerr(e2),
        .clk(clk_2), .reset(reset_2), .start(start_2),
        .command(command_2), .error_mask(error_mask_2),
        .bit_tick(bit_tick_2), .serial_out(serial_out_2), .busy(busy_2), .done(done_2),
        .encoded_word(encoded_word_2), .channel_word(channel_word_2),
        .error_weight(error_weight_2), .difference(difference_2),
        .equal(equal_2), .within_threshold(within_threshold_2)
    );

    tb_core #(.CPT(7)) run_cpt7 (
        .finished(f7), .nerr(e7),
        .clk(clk_7), .reset(reset_7), .start(start_7),
        .command(command_7), .error_mask(error_mask_7),
        .bit_tick(bit_tick_7), .serial_out(serial_out_7), .busy(busy_7), .done(done_7),
        .encoded_word(encoded_word_7), .channel_word(channel_word_7),
        .error_weight(error_weight_7), .difference(difference_7),
        .equal(equal_7), .within_threshold(within_threshold_7)
    );

    initial begin
        $dumpfile("tb_protected_transmitter.vcd");
        $dumpvars(0, tb_protected_transmitter);
        wait (f4 === 1'b1 && f2 === 1'b1 && f7 === 1'b1);
        all_done = 1'b1;
        if (e4 == 0 && e2 == 0 && e7 == 0)
            $display("PASS: all 10 verification requirements passed for CYCLES_PER_TICK = 4, 2 and 7 with 0 errors.");
        else
            $display("FAIL: %0d error(s) for CPT=4, %0d error(s) for CPT=2, %0d error(s) for CPT=7.", e4, e2, e7);
        $finish;
    end

    initial begin
        #1_000_000;
        if (!all_done) begin
            $display("FAIL: Simulation timed out.");
            $finish;
        end
    end
endmodule
