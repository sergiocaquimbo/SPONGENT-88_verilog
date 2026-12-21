`timescale 1ns / 1ps

module tb_spongent_squeezing;

    parameter integer CLK_PERIOD_NS = 10000;

    reg clk;
    reg rst;
    reg clear;
    reg capture;

    reg [87:0] state_in;

    wire [87:0] hash_out;
    wire [3:0] block_count;
    wire full;

    // Verification signals
    reg [87:0] expected_hash;
    reg [3:0] expected_count;
    reg expected_full;

    integer tests = 0;
    integer errors = 0;

    // ----------------------------------
    // DUT
    // ----------------------------------

    spongent_squeezing dut (
        .clk(clk),
        .rst(rst),
        .clear(clear),
        .capture(capture),
        .state_in(state_in),
        .hash_out(hash_out),
        .block_count(block_count),
        .full(full)
    );

    // ----------------------------------
    // Clock generation: 100 kHz
    // ----------------------------------

    initial clk = 0;

    always #(CLK_PERIOD_NS / 2) clk = ~clk;

    // ----------------------------------
    // Verification task
    // ----------------------------------

    task check_cycle;

        input reset_value;
        input clear_value;
        input capture_value;

        input [87:0] input_state;
        input [87:0] reference_hash;
        input [3:0] reference_count;
        input reference_full;

        begin

            @(negedge clk);

            tests = tests + 1;

            rst = reset_value;
            clear = clear_value;
            capture = capture_value;

            state_in = input_state;

            expected_hash = reference_hash;
            expected_count = reference_count;
            expected_full = reference_full;

            // Wait for register update
            @(posedge clk);
            #1;

            // Verify hash, counter and full flag
            if ((hash_out !== expected_hash) ||
                (block_count !== expected_count) ||
                (full !== expected_full)) begin

                $display("FAIL: Test %0d", tests);

                $display("Expected: Hash=%h Count=%d Full=%b",
                         expected_hash,
                         expected_count,
                         expected_full);

                $display("Obtained: Hash=%h Count=%d Full=%b",
                         hash_out,
                         block_count,
                         full);

                errors = errors + 1;

            end
            else begin

                $display("PASS: Test %02d | Count=%d Full=%b Hash=%h",
                         tests,
                         block_count,
                         full,
                         hash_out);

            end

        end

    endtask

    // ----------------------------------
    // Test sequence
    // ----------------------------------

    initial begin

        rst = 1;
        clear = 0;
        capture = 0;

        state_in = 0;

        $display("======================================");
        $display("   SPONGENT-88 SQUEEZING TESTBENCH");
        $display("======================================");

        // ----------------------------------
        // TEST 1: Reset
        // ----------------------------------

        check_cycle(1, 1, 1,
                    88'hFFFFFFFFFFFFFFFFFFFFFF,
                    88'h0, 4'd0, 0);

        // ----------------------------------
        // TEST 2: Idle
        // ----------------------------------

        check_cycle(0, 0, 0,
                    88'hFFFFFFFFFFFFFFFFFFFFFF,
                    88'h0, 4'd0, 0);

        // ----------------------------------
        // TEST 3: First byte
        // ----------------------------------

        check_cycle(0, 0, 1,
                    {80'hA5A5A5A5A5A5A5A5A5A5, 8'h01},
                    88'h01, 4'd1, 0);

        // ----------------------------------
        // TEST 4: Second byte
        // ----------------------------------

        check_cycle(0, 0, 1,
                    {80'hFFFFFFFFFFFFFFFFFFFF, 8'h23},
                    88'h0123, 4'd2, 0);

        // ----------------------------------
        // TEST 5: Hold between captures
        // ----------------------------------

        check_cycle(0, 0, 0,
                    88'hFFFFFFFFFFFFFFFFFFFFFF,
                    88'h0123, 4'd2, 0);

        // ----------------------------------
        // TESTS 6-14: Remaining nine bytes
        // ----------------------------------

        check_cycle(0, 0, 1,
                    88'h45,
                    88'h012345, 4'd3, 0);

        check_cycle(0, 0, 1,
                    88'h67,
                    88'h01234567, 4'd4, 0);

        check_cycle(0, 0, 1,
                    88'h89,
                    88'h0123456789, 4'd5, 0);

        check_cycle(0, 0, 1,
                    88'hAB,
                    88'h0123456789AB, 4'd6, 0);

        check_cycle(0, 0, 1,
                    88'hCD,
                    88'h0123456789ABCD, 4'd7, 0);

        check_cycle(0, 0, 1,
                    88'hEF,
                    88'h0123456789ABCDEF, 4'd8, 0);

        check_cycle(0, 0, 1,
                    88'h01,
                    88'h0123456789ABCDEF01, 4'd9, 0);

        check_cycle(0, 0, 1,
                    88'h23,
                    88'h0123456789ABCDEF0123, 4'd10, 0);

        check_cycle(0, 0, 1,
                    88'h45,
                    88'h0123456789ABCDEF012345, 4'd11, 1);

        // ----------------------------------
        // TEST 15: Hold completed hash
        // ----------------------------------

        check_cycle(0, 0, 0,
                    88'h00,
                    88'h0123456789ABCDEF012345, 4'd11, 1);

        // ----------------------------------
        // TEST 16: Extra capture ignored
        // ----------------------------------

        check_cycle(0, 0, 1,
                    88'hFF,
                    88'h0123456789ABCDEF012345, 4'd11, 1);

        // ----------------------------------
        // TEST 17: Clear priority over capture
        // ----------------------------------

        check_cycle(0, 1, 1,
                    88'hFF,
                    88'h0, 4'd0, 0);

        // ----------------------------------
        // TEST 18: First byte of new hash
        // ----------------------------------

        check_cycle(0, 0, 1,
                    88'hAA,
                    88'hAA, 4'd1, 0);

        // ----------------------------------
        // TEST 19: Capture zero byte
        // ----------------------------------

        check_cycle(0, 0, 1,
                    88'h00,
                    88'hAA00, 4'd2, 0);

        // ----------------------------------
        // TEST 20: Final reset
        // ----------------------------------

        check_cycle(1, 0, 1,
                    88'hFF,
                    88'h0, 4'd0, 0);

        // ----------------------------------
        // FINAL RESULT
        // ----------------------------------

        $display("======================================");
        $display("Total tests: %0d", tests);

        if (errors == 0)
            $display("RESULTADO: TODOS LOS TESTS PASARON");
        else
            $display("RESULTADO: %0d ERRORES", errors);

        $display("======================================");

        $finish;

    end

endmodule