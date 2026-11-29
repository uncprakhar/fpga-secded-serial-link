`timescale 1ns / 1ps

module tb_serial_loopback;
    localparam integer CPT = 4;

    reg        clk, reset, start;
    reg  [3:0] command_in;
    reg  [7:0] error_mask;
    wire       serial_line, tx_busy, tx_done, rx_busy;
    wire [7:0] encoded_word, channel_word, received_word, corrected_word;
    wire [3:0] error_weight, command_out;
    wire       command_valid, word_valid;
    wire       no_error, single_error_corrected, double_error_detected, frame_error;

    reg        rx_line;
    wire       rx_tick;
    wire [7:0] rx_received_word, rx_corrected_word;
    wire [3:0] rx_command;
    wire       rx_command_valid, rx_word_valid, rx_only_busy;
    wire       rx_no_error, rx_single_error_corrected, rx_double_error_detected, rx_frame_error;

    serial_loopback #(.CYCLES_PER_TICK(CPT)) dut (
        .clk(clk), .reset(reset), .start(start),
        .command_in(command_in), .error_mask(error_mask),
        .serial_line(serial_line), .tx_busy(tx_busy), .tx_done(tx_done), .rx_busy(rx_busy),
        .encoded_word(encoded_word), .channel_word(channel_word),
        .received_word(received_word), .corrected_word(corrected_word),
        .error_weight(error_weight), .command_out(command_out),
        .command_valid(command_valid), .word_valid(word_valid),
        .no_error(no_error), .single_error_corrected(single_error_corrected),
        .double_error_detected(double_error_detected), .frame_error(frame_error)
    );

    tick_generator #(.CYCLES_PER_TICK(CPT)) rx_tickgen (
        .clk(clk), .reset(reset), .tick(rx_tick)
    );

    protected_receiver rx_only (
        .clk(clk), .reset(reset), .bit_tick(rx_tick), .serial_in(rx_line),
        .received_word(rx_received_word), .corrected_word(rx_corrected_word),
        .command(rx_command), .command_valid(rx_command_valid),
        .word_valid(rx_word_valid), .busy(rx_only_busy),
        .no_error(rx_no_error), .single_error_corrected(rx_single_error_corrected),
        .double_error_detected(rx_double_error_detected), .frame_error(rx_frame_error)
    );

    wire bit_tick = dut.bit_tick;

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer errors = 0;
    integer frames = 0;
    integer cv_count = 0, wv_count = 0, fe_count = 0;
    integer exp_cv = 0, exp_wv = 0, exp_fe = 0;
    integer i, j, k, n;
    reg prev_cv = 1'b0, prev_wv = 1'b0, prev_fe = 1'b0;
    reg done_flag = 1'b0;
    reg [7:0] keep_word;
    reg [3:0] keep_cmd;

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
        integer b;
        begin
            popcount = 0;
            for (b = 0; b < 8; b = b + 1)
                popcount = popcount + x[b];
        end
    endfunction

    task chk;
        input ok;
        input [8*48:1] msg;
        begin
            if (!ok) begin
                $display("FAIL %0s @ %0t ns", msg, $time);
                errors = errors + 1;
            end
        end
    endtask

    always @(negedge clk) begin
        if (command_valid === 1'b1) cv_count = cv_count + 1;
        if (word_valid === 1'b1) wv_count = wv_count + 1;
        if (frame_error === 1'b1) fe_count = fe_count + 1;
        if (command_valid === 1'b1 && word_valid !== 1'b1) chk(1'b0, "command_valid without word_valid");
        if (word_valid === 1'b1 && frame_error === 1'b1) chk(1'b0, "word_valid and frame_error together");
        if ((word_valid === 1'b1 || frame_error === 1'b1) && rx_busy !== 1'b0) chk(1'b0, "rx_busy high in event cycle");
        if (command_valid === 1'b1 && prev_cv === 1'b1) chk(1'b0, "command_valid longer than one cycle");
        if (word_valid === 1'b1 && prev_wv === 1'b1) chk(1'b0, "word_valid longer than one cycle");
        if (frame_error === 1'b1 && prev_fe === 1'b1) chk(1'b0, "frame_error longer than one cycle");
        prev_cv = command_valid;
        prev_wv = word_valid;
        prev_fe = frame_error;
    end

    task next_tick;
        reg t;
        begin
            t = 1'b0;
            while (t !== 1'b1) begin
                @(posedge clk);
                t = bit_tick;
                #1;
            end
        end
    endtask

    task run_frame;
        input [3:0] cmd;
        input [7:0] mask;
        input [1:0] align;
        input       scramble;
        reg   [7:0] w;
        reg   [3:0] wt;
        integer     t;
        begin
            w  = ref_enc(cmd) ^ mask;
            wt = popcount(mask);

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

            command_in = cmd;
            error_mask = mask;
            start = 1'b1;
            #1;
            chk(encoded_word === ref_enc(cmd) && channel_word === w && error_weight === wt, "transmitter monitors wrong");
            @(posedge clk); #1;
            chk(tx_busy === 1'b1, "start not accepted");
            @(negedge clk);
            start = 1'b0;

            next_tick;
            chk(serial_line === 1'b0 && rx_busy === 1'b0, "edge k: start bit on line, receiver still idle");
            if (scramble) begin
                @(negedge clk);
                command_in = ~cmd;
                error_mask = 8'h00;
            end

            next_tick;
            chk(rx_busy === 1'b1 && word_valid === 1'b0 && frame_error === 1'b0, "edge s: rx_busy should be 1");
            for (t = 1; t <= 8; t = t + 1) begin
                next_tick;
                chk(rx_busy === 1'b1 && word_valid === 1'b0 && frame_error === 1'b0, "rx_busy should stay 1 in frame");
            end

            next_tick;
            chk(rx_busy === 1'b0 && word_valid === 1'b1 && frame_error === 1'b0, "edge s+9: word_valid expected");
            chk(tx_done === 1'b1, "tx_done expected at edge s+9");
            chk(received_word === w, "received_word wrong");
            exp_wv = exp_wv + 1;
            if (wt == 0) begin
                chk(no_error === 1'b1 && single_error_corrected === 1'b0 && double_error_detected === 1'b0, "no_error status wrong");
                chk(corrected_word === ref_enc(cmd), "corrected_word wrong");
                chk(command_valid === 1'b1 && command_out === cmd, "command_valid/command_out wrong");
                exp_cv = exp_cv + 1;
            end
            else if (wt == 1) begin
                chk(no_error === 1'b0 && single_error_corrected === 1'b1 && double_error_detected === 1'b0, "single error status wrong");
                chk(corrected_word === ref_enc(cmd), "single error not corrected");
                chk(command_valid === 1'b1 && command_out === cmd, "corrected command wrong");
                exp_cv = exp_cv + 1;
            end
            else begin
                chk(no_error === 1'b0 && single_error_corrected === 1'b0 && double_error_detected === 1'b1, "double error status wrong");
                chk(command_valid === 1'b0, "command_valid after double error");
            end
            frames = frames + 1;
        end
    endtask

    task reset_during;
        input integer where;
        begin
            @(negedge clk);
            while (bit_tick !== 1'b0) @(negedge clk);
            command_in = 4'h6;
            error_mask = 8'h00;
            start = 1'b1;
            @(negedge clk);
            start = 1'b0;
            next_tick;
            if (where >= 1) repeat (4) next_tick;
            if (where == 2) repeat (5) next_tick;
            @(negedge clk);
            reset = 1'b1;
            @(posedge clk); #1;
            chk(rx_busy === 1'b0 && tx_busy === 1'b0 && received_word === 8'h00 && serial_line === 1'b1, "not idle after reset");
            @(negedge clk);
            reset = 1'b0;
            repeat (14 * CPT) begin
                @(posedge clk); #1;
                chk(rx_busy === 1'b0 && word_valid === 1'b0 && frame_error === 1'b0 && command_valid === 1'b0, "event after reset");
            end
        end
    endtask

    integer rx_wv_cnt = 0, rx_fe_cnt = 0, rx_cv_cnt = 0;
    always @(negedge clk) begin
        if (rx_word_valid === 1'b1) rx_wv_cnt = rx_wv_cnt + 1;
        if (rx_frame_error === 1'b1) rx_fe_cnt = rx_fe_cnt + 1;
        if (rx_command_valid === 1'b1) rx_cv_cnt = rx_cv_cnt + 1;
    end

    task rx_tick_edge;
        reg t;
        begin
            t = 1'b0;
            while (t !== 1'b1) begin
                @(posedge clk);
                t = rx_tick;
                #1;
            end
        end
    endtask

    task rx_send;
        input [7:0] w;
        input       stopbit;
        integer     b;
        begin
            rx_tick_edge;
            @(negedge clk) rx_line = 1'b0;
            rx_tick_edge;
            chk(rx_only_busy === 1'b1, "rx_only: busy not set at edge s");
            for (b = 0; b < 8; b = b + 1) begin
                @(negedge clk) rx_line = w[b];
                rx_tick_edge;
            end
            @(negedge clk) rx_line = stopbit;
            rx_tick_edge;
            chk(rx_only_busy === 1'b0, "rx_only: busy not cleared at edge s+9");
            if (stopbit) begin
                chk(rx_word_valid === 1'b1 && rx_frame_error === 1'b0 && rx_received_word === w, "rx_only: good frame wrong");
            end
            else begin
                chk(rx_frame_error === 1'b1 && rx_word_valid === 1'b0 && rx_command_valid === 1'b0, "rx_only: frame_error expected");
                chk(rx_received_word === keep_word && rx_command === keep_cmd, "rx_only: data_out changed on frame error");
            end
            @(negedge clk) rx_line = 1'b1;
            @(posedge clk); #1;
            chk(rx_frame_error === 1'b0 && rx_word_valid === 1'b0, "rx_only: event longer than one cycle");
        end
    endtask

    initial begin
        reset = 1'b1;
        start = 1'b0;
        command_in = 4'h0;
        error_mask = 8'h00;
        rx_line = 1'b1;
        repeat (3) @(posedge clk);
        #1;
        chk(rx_busy === 1'b0 && word_valid === 1'b0 && frame_error === 1'b0 && received_word === 8'h00, "reset state");
        @(negedge clk);
        reset = 1'b0;

        for (i = 0; i < 16; i = i + 1)
            run_frame(i[3:0], 8'h00, (i % 2) ? 2'd1 : 2'd2, 1'b0);

        for (i = 0; i < 4; i = i + 1)
            for (j = 0; j < 8; j = j + 1)
                run_frame((i == 0) ? 4'h0 : (i == 1) ? 4'h5 : (i == 2) ? 4'hA : 4'hF, 8'h01 << j, 2'd2, 1'b0);

        for (n = 0; n < 2; n = n + 1)
            for (j = 0; j < 7; j = j + 1)
                for (k = j + 1; k < 8; k = k + 1)
                    run_frame((n == 0) ? 4'h3 : 4'hC, (8'h01 << j) | (8'h01 << k), 2'd2, 1'b0);

        run_frame(4'h9, 8'h04, 2'd2, 1'b0);
        run_frame(4'h2, 8'h00, 2'd0, 1'b0);
        run_frame(4'hB, 8'h81, 2'd0, 1'b0);
        run_frame(4'h7, 8'h00, 2'd0, 1'b0);
        run_frame(4'hE, 8'h00, 2'd0, 1'b0);
        run_frame(4'h1, 8'h00, 2'd2, 1'b1);
        run_frame(4'h4, 8'h20, 2'd0, 1'b0);

        reset_during(0);
        reset_during(1);
        reset_during(2);
        run_frame(4'hD, 8'h00, 2'd1, 1'b0);

        rx_send(ref_enc(4'h6), 1'b1);
        keep_word = rx_received_word;
        keep_cmd = rx_command;
        chk(keep_cmd === 4'h6, "rx_only: good frame command wrong");
        rx_send(ref_enc(4'h9), 1'b0);
        rx_send(ref_enc(4'hC), 1'b1);
        chk(rx_command === 4'hC && rx_corrected_word === ref_enc(4'hC), "rx_only: good frame after frame error wrong");

        repeat (4 * CPT) @(negedge clk);
        chk(rx_wv_cnt == 2 && rx_fe_cnt == 1 && rx_cv_cnt == 2, "rx_only: unexpected or missing events");
        chk(cv_count == exp_cv && wv_count == exp_wv && fe_count == exp_fe, "event count mismatch");

        done_flag = 1'b1;
        if (errors == 0)
            $display("PASS: all 8 verification requirements passed with 0 errors (%0d loopback frames, %0d command_valid pulses).", frames, cv_count);
        else
            $display("FAIL: %0d error(s).", errors);
        $finish;
    end

    initial begin
        #1_000_000;
        if (!done_flag) begin
            $display("FAIL: Simulation timed out.");
            $finish;
        end
    end
endmodule
