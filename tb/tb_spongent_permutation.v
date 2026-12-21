`timescale 1ns / 1ps

module tb_spongent_permutation;

    parameter integer CLK_PERIOD_NS = 10000;

    reg clk;
    reg rst;
    reg start;

    reg [87:0] state_in;

    wire [87:0] state_out;
    wire busy;
    wire done;

    // Reference model signals
    reg [87:0] reference_state;
    wire [87:0] reference_out;

    reg [5:0] expected_constant;
    reg [5:0] expected_round;
    reg [4:0] expected_nibble;

    // Internal DUT signals
    wire [5:0] actual_constant;
    wire [5:0] actual_round;
    wire [4:0] actual_nibble;

    // Verification counters
    integer errors = 0;
    integer permutations = 0;
    integer total_rounds = 0;
    integer total_cycles = 0;

    // ----------------------------------
    // DUT: Serial permutation
    // ----------------------------------

    spongent_permutation dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .state_in(state_in),
        .state_out(state_out),
        .busy(busy),
        .done(done)
    );

    // ----------------------------------
    // Parallel round reference
    // ----------------------------------

    spongent_round reference_inst (
        .state_in(reference_state),
        .round_constant(expected_constant),
        .state_out(reference_out)
    );

    // Expose internal DUT signals
    assign actual_constant = dut.round_constant;
    assign actual_round = dut.round_counter;
    assign actual_nibble = dut.nibble_counter;

    // ----------------------------------
    // Clock generation: 100 kHz
    // ----------------------------------

    initial clk = 0;

    always #(CLK_PERIOD_NS / 2) clk = ~clk;

    // ----------------------------------
    // Permutation verification task
    // ----------------------------------

    task check_permutation;

        input [87:0] initial_state;
        input [87:0] golden_state;
        input inject_start;

        reg [87:0] held_state;

        integer errors_before;
        integer processing_cycles;

        begin

            permutations = permutations + 1;

            errors_before = errors;
            processing_cycles = 0;

            $display("======================================");
            $display("PERMUTATION TEST %0d", permutations);
            $display("Initial state: %h", initial_state);

            // ----------------------------------
            // Start permutation
            // ----------------------------------

            @(negedge clk);

            rst = 0;
            start = 1;

            state_in = initial_state;

            reference_state = initial_state;
            expected_constant = 6'h05;

            expected_round = 6'd0;
            expected_nibble = 5'd0;

            @(posedge clk);
            #1;

            // Verify start acceptance
            if ((busy !== 1'b1) ||
                (done !== 1'b0) ||
                (state_out !== initial_state)) begin

                $display("FAIL: Start or initial state");
                errors = errors + 1;

            end
            else begin

                $display("PASS: Start accepted");

            end

            // ----------------------------------
            // Process exactly 990 cycles
            // ----------------------------------

            repeat (990) begin

                @(negedge clk);

                start = 0;

                // Attempt to restart while busy
                if (inject_start &&
                    expected_round == 6'd10 &&
                    expected_nibble == 5'd7) begin

                    start = 1;
                    state_in = ~initial_state;

                    $display("Injecting start while busy");

                end

                #1;

                // Verify internal counters
                if ((actual_round !== expected_round) ||
                    (actual_nibble !== expected_nibble)) begin

                    $display("FAIL: Counter mismatch");

                    $display("Expected round=%d nibble=%d",
                             expected_round, expected_nibble);

                    $display("Obtained round=%d nibble=%d",
                             actual_round, actual_nibble);

                    errors = errors + 1;

                end

                // Verify LFSR constant
                if (actual_constant !== expected_constant) begin

                    $display("FAIL: LFSR mismatch");
                    $display("Expected: %h", expected_constant);
                    $display("Obtained: %h", actual_constant);

                    errors = errors + 1;

                end

                // Verify active processing
                if ((busy !== 1'b1) ||
                    (done !== 1'b0)) begin

                    $display("FAIL: Invalid busy/done during processing");
                    errors = errors + 1;

                end

                @(posedge clk);
                #1;

                processing_cycles = processing_cycles + 1;
                total_cycles = total_cycles + 1;

                // ----------------------------------
                // Verify completion timing
                // ----------------------------------

                if ((expected_round == 6'd44) &&
                    (expected_nibble == 5'd21)) begin

                    if ((busy !== 1'b0) ||
                        (done !== 1'b1)) begin

                        $display("FAIL: Invalid final busy/done");
                        errors = errors + 1;

                    end

                end
                else begin

                    if ((busy !== 1'b1) ||
                        (done !== 1'b0)) begin

                        $display("FAIL: Premature completion");
                        errors = errors + 1;

                    end

                end

                // ----------------------------------
                // End of round
                // ----------------------------------

                if (expected_nibble == 5'd21) begin

                    total_rounds = total_rounds + 1;

                    // Compare serial and parallel states
                    if (state_out !== reference_out) begin

                        $display("FAIL: Round %0d",
                                 expected_round + 1);

                        $display("Parallel: %h", reference_out);
                        $display("Serial:   %h", state_out);

                        errors = errors + 1;

                    end

                    // Advance reference model
                    reference_state = reference_out;

                    expected_constant = {
                        expected_constant[4:0],
                        expected_constant[5] ^
                        expected_constant[4]
                    };

                    expected_nibble = 5'd0;

                    if (expected_round != 6'd44)
                        expected_round = expected_round + 1'b1;

                end
                else begin

                    expected_nibble = expected_nibble + 1'b1;

                end

            end

            // ----------------------------------
            // Final permutation result
            // ----------------------------------

            if ((state_out !== golden_state) ||
                (state_out !== reference_state)) begin

                $display("FAIL: Final permutation state");
                $display("Golden:    %h", golden_state);
                $display("Reference: %h", reference_state);
                $display("Obtained:  %h", state_out);

                errors = errors + 1;

            end

            // Verify last LFSR state
            if (actual_constant !== 6'h3F) begin

                $display("FAIL: Final LFSR state");
                errors = errors + 1;

            end

            // ----------------------------------
            // Verify done pulse and state hold
            // ----------------------------------

            @(negedge clk);

            start = 0;

            held_state = state_out;

            @(posedge clk);
            #1;

            if ((done !== 1'b0) ||
                (busy !== 1'b0) ||
                (state_out !== held_state)) begin

                $display("FAIL: Idle state or done pulse");
                errors = errors + 1;

            end

            // ----------------------------------
            // Report permutation result
            // ----------------------------------

            if (errors == errors_before)
                $display("PASS: Complete permutation");
            else
                $display("FAIL: Complete permutation");

            $display("Processing cycles: %0d",
                     processing_cycles);

            $display("Golden state: %h", golden_state);

            $display("Serial state: %h", state_out);

        end

    endtask

    // ----------------------------------
    // Test sequence
    // ----------------------------------

    initial begin

        rst = 1;
        start = 0;

        state_in = 88'b0;
        reference_state = 88'b0;

        expected_constant = 6'h05;
        expected_round = 6'd0;
        expected_nibble = 5'd0;

        $display("======================================");
        $display("  SPONGENT-88 PERMUTATION TESTBENCH");
        $display("======================================");

        // Verify reset
        @(posedge clk);
        #1;

        if ((busy !== 1'b0) ||
            (done !== 1'b0) ||
            (state_out !== 88'b0)) begin

            $display("FAIL: Reset");
            errors = errors + 1;

        end
        else begin

            $display("PASS: Reset");

        end

        // ----------------------------------
        // TEST 1: Zero initial state
        // ----------------------------------

        check_permutation(
            88'h0000000000000000000000,
            88'h7CC08139EB7F16CFCEF382,
            1'b0
        );

        // ----------------------------------
        // TEST 2: Non-zero state and busy start
        // ----------------------------------

        check_permutation(
            88'h0123456789ABCDEF012345,
            88'hEBBABBB98531BB7AF945DF,
            1'b1
        );

        // ----------------------------------
        // TEST 3: All bits set
        // ----------------------------------

        check_permutation(
            88'hFFFFFFFFFFFFFFFFFFFFFF,
            88'h3D84A949EF126533FEBC02,
            1'b0
        );

        // ----------------------------------
        // FINAL RESULT
        // ----------------------------------

        $display("======================================");
        $display("Total permutations: %0d", permutations);
        $display("Total rounds: %0d", total_rounds);
        $display("Total processing cycles: %0d", total_cycles);

        if (errors == 0)
            $display("RESULTADO: TODOS LOS TESTS PASARON");
        else
            $display("RESULTADO: %0d ERRORES", errors);

        $display("======================================");

        $finish;

    end

endmodule