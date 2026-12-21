`timescale 1ns / 1ps

module tb_spongent_controller;

    parameter integer CLK_PERIOD_NS = 10000;

    reg clk;
    reg rst;
    reg start;

    // Padding interface
    reg pad_valid;
    reg pad_last;
    wire pad_ready;

    // Permutation interface
    reg perm_busy;
    reg perm_done;

    wire perm_start;
    wire perm_use_absorb;

    // Absorbing control
    wire absorb_zero_state;

    // Squeezing interface
    reg [3:0] squeeze_count;

    wire squeeze_clear;
    wire squeeze_capture;

    // Global status
    wire busy;
    wire done;

    // Simulated permutation latency
    reg [2:0] permutation_timer;

    // Verification counters
    integer errors = 0;

    integer absorbed_blocks = 0;
    integer absorb_starts = 0;
    integer squeeze_starts = 0;
    integer captures = 0;
    integer final_blocks = 0;
    integer blocked_cycles = 0;

    integer messages = 0;
    integer clear_count = 0;

    integer total_perm_requests = 0;
    integer total_captures = 0;

    // ----------------------------------
    // DUT
    // ----------------------------------

    spongent_controller dut (
        .clk(clk),
        .rst(rst),
        .start(start),

        .pad_valid(pad_valid),
        .pad_last(pad_last),
        .pad_ready(pad_ready),

        .perm_busy(perm_busy),
        .perm_done(perm_done),
        .perm_start(perm_start),
        .perm_use_absorb(perm_use_absorb),

        .absorb_zero_state(absorb_zero_state),

        .squeeze_count(squeeze_count),
        .squeeze_clear(squeeze_clear),
        .squeeze_capture(squeeze_capture),

        .busy(busy),
        .done(done)
    );

    // ----------------------------------
    // Clock generation: 100 kHz
    // ----------------------------------

    initial clk = 0;

    always #(CLK_PERIOD_NS / 2) clk = ~clk;

    // ----------------------------------
    // Simplified permutation model
    // ----------------------------------

    always @(posedge clk) begin

        if (rst) begin

            perm_busy <= 1'b0;
            perm_done <= 1'b0;

            permutation_timer <= 3'd0;

        end
        else begin

            perm_done <= 1'b0;

            if (perm_busy) begin

                if (permutation_timer == 3'd1) begin

                    perm_busy <= 1'b0;
                    perm_done <= 1'b1;

                    permutation_timer <= 3'd0;

                end
                else begin

                    permutation_timer <= permutation_timer - 1'b1;

                end

            end
            else if (perm_start) begin

                perm_busy <= 1'b1;
                permutation_timer <= 3'd4;

            end

        end

    end

    // ----------------------------------
    // Simplified squeezing model
    // ----------------------------------

    always @(posedge clk) begin

        if (rst || squeeze_clear) begin

            squeeze_count <= 4'd0;

        end
        else if (squeeze_capture &&
                 squeeze_count < 4'd11) begin

            squeeze_count <= squeeze_count + 1'b1;

        end

    end

    // ----------------------------------
    // Protocol verification monitor
    // ----------------------------------

    always @(posedge clk) begin

        if (rst) begin

            absorbed_blocks = 0;
            absorb_starts = 0;
            squeeze_starts = 0;
            captures = 0;
            final_blocks = 0;
            blocked_cycles = 0;

            clear_count = 0;

            total_perm_requests = 0;
            total_captures = 0;

        end
        else begin

            // New message initialization
            if (squeeze_clear) begin

                absorbed_blocks = 0;
                absorb_starts = 0;
                squeeze_starts = 0;
                captures = 0;
                final_blocks = 0;
                blocked_cycles = 0;

                clear_count = clear_count + 1;

            end

            // Verify backpressure
            if (pad_ready && perm_busy) begin

                $display("FAIL: Padding ready while permutation busy");
                errors = errors + 1;

            end

            if (pad_valid && !pad_ready)
                blocked_cycles = blocked_cycles + 1;

            // Verify accepted padding blocks
            if (pad_valid && pad_ready) begin

                absorbed_blocks = absorbed_blocks + 1;

                if (pad_last)
                    final_blocks = final_blocks + 1;

                if (!perm_start || !perm_use_absorb) begin

                    $display("FAIL: Invalid absorption request");
                    errors = errors + 1;

                end

            end

            // Verify permutation requests
            if (perm_start) begin

                total_perm_requests = total_perm_requests + 1;

                if (perm_busy) begin

                    $display("FAIL: Permutation started while busy");
                    errors = errors + 1;

                end

                if (perm_use_absorb) begin

                    // Verify zero state for first block
                    if ((absorb_starts == 0 &&
                         absorb_zero_state !== 1'b1) ||
                        (absorb_starts != 0 &&
                         absorb_zero_state !== 1'b0)) begin

                        $display("FAIL: First block selection");
                        errors = errors + 1;

                    end

                    if (!(pad_valid && pad_ready)) begin

                        $display("FAIL: Absorption without valid block");
                        errors = errors + 1;

                    end

                    absorb_starts = absorb_starts + 1;

                    $display("PASS: Absorption permutation %0d",
                             absorb_starts);

                end
                else begin

                    if (!squeeze_capture) begin

                        $display("FAIL: Invalid squeezing permutation");
                        errors = errors + 1;

                    end

                    squeeze_starts = squeeze_starts + 1;

                end

            end

            // Verify squeezing captures
            if (squeeze_capture) begin

                captures = captures + 1;
                total_captures = total_captures + 1;

                if (perm_busy ||
                    squeeze_count >= 4'd11 ||
                    final_blocks != 1) begin

                    $display("FAIL: Invalid squeezing capture");
                    errors = errors + 1;

                end

                // First ten captures require another permutation
                if (squeeze_count < 4'd10 && !perm_start) begin

                    $display("FAIL: Missing squeeze permutation");
                    errors = errors + 1;

                end

                // Last capture must not start another permutation
                if (squeeze_count == 4'd10 && perm_start) begin

                    $display("FAIL: Unnecessary final permutation");
                    errors = errors + 1;

                end

                $display("PASS: Squeezing capture %0d", captures);

            end

            // Start must be ignored during processing
            if (start && busy && squeeze_clear) begin

                $display("FAIL: Restart accepted while busy");
                errors = errors + 1;

            end

        end

    end

    // ----------------------------------
    // Start a new message
    // ----------------------------------

    task begin_message;

        begin

            @(negedge clk);

            start = 1;

            @(posedge clk);
            #1;

            if ((busy !== 1'b1) ||
                (done !== 1'b0) ||
                (squeeze_count !== 4'd0)) begin

                $display("FAIL: Message initialization");
                errors = errors + 1;

            end
            else begin

                $display("PASS: Message initialized");

            end

            @(negedge clk);

            start = 0;

        end

    endtask

    // ----------------------------------
    // Send a padded block
    // ----------------------------------

    task send_block;

        input final_block;
        input inject_start;

        reg accepted;

        begin

            @(negedge clk);

            pad_valid = 1'b1;
            pad_last = final_block;
            start = inject_start;

            @(posedge clk);

            accepted = pad_ready;

            @(negedge clk);

            start = 1'b0;

            // Hold input until accepted
            while (!accepted) begin

                @(posedge clk);

                accepted = pad_ready;

                @(negedge clk);

            end

            pad_valid = 1'b0;
            pad_last = 1'b0;

        end

    endtask

    // ----------------------------------
    // Verify completed message
    // ----------------------------------

    task check_done;

        input [31:0] expected_blocks;
        input require_stall;

        begin

            @(posedge done);
            #1;

            messages = messages + 1;

            if ((busy !== 1'b0) ||
                (squeeze_count !== 4'd11) ||
                (absorbed_blocks != expected_blocks) ||
                (absorb_starts != expected_blocks) ||
                (squeeze_starts != 10) ||
                (captures != 11) ||
                (final_blocks != 1)) begin

                $display("FAIL: Message completion");
                errors = errors + 1;

            end
            else begin

                $display("PASS: Message completed");

            end

            if (require_stall && blocked_cycles == 0) begin

                $display("FAIL: Backpressure was not exercised");
                errors = errors + 1;

            end

            $display("Absorbed blocks: %0d", absorbed_blocks);
            $display("Absorption permutations: %0d", absorb_starts);
            $display("Squeezing permutations: %0d", squeeze_starts);
            $display("Squeezing captures: %0d", captures);
            $display("Blocked cycles: %0d", blocked_cycles);

            // Verify one-cycle done pulse
            @(posedge clk);
            #1;

            if ((done !== 1'b0) ||
                (busy !== 1'b0)) begin

                $display("FAIL: Invalid done pulse");
                errors = errors + 1;

            end

        end

    endtask

    // ----------------------------------
    // Main test sequence
    // ----------------------------------

    initial begin

        rst = 1;
        start = 0;

        pad_valid = 0;
        pad_last = 0;

        $display("======================================");
        $display("   SPONGENT-88 CONTROLLER TESTBENCH");
        $display("======================================");

        @(posedge clk);
        #1;

        if ((busy !== 1'b0) || (done !== 1'b0)) begin

            $display("FAIL: Reset");
            errors = errors + 1;

        end
        else begin

            $display("PASS: Reset");

        end

        @(negedge clk);

        rst = 0;

        // ----------------------------------
        // TEST 1: Three padded blocks
        // ----------------------------------

        $display("--------------------------------------");
        $display("MESSAGE TEST 1");

        begin_message();

        send_block(1'b0, 1'b0);
        send_block(1'b0, 1'b1);
        send_block(1'b1, 1'b0);

        check_done(3, 1'b1);

        // ----------------------------------
        // TEST 2: Single padded block
        // ----------------------------------

        $display("--------------------------------------");
        $display("MESSAGE TEST 2");

        begin_message();

        send_block(1'b1, 1'b0);

        check_done(1, 1'b0);

        // ----------------------------------
        // Verify accumulated totals
        // ----------------------------------

        if ((messages != 2) ||
            (clear_count != 2) ||
            (total_perm_requests != 24) ||
            (total_captures != 22)) begin

            $display("FAIL: Global totals");
            errors = errors + 1;

        end

        // ----------------------------------
        // FINAL RESULT
        // ----------------------------------

        $display("======================================");
        $display("Total messages: %0d", messages);
        $display("Total permutation requests: %0d",
                 total_perm_requests);
        $display("Total squeezing captures: %0d",
                 total_captures);

        if (errors == 0)
            $display("RESULTADO: TODOS LOS TESTS PASARON");
        else
            $display("RESULTADO: %0d ERRORES", errors);

        $display("======================================");

        $finish;

    end

    // ----------------------------------
    // Simulation timeout
    // ----------------------------------

    initial begin

        #(500 * CLK_PERIOD_NS);

        $display("FAIL: Simulation timeout");
        $finish;

    end

endmodule