`timescale 1ns / 1ps

module tb_spongent_round;

    reg [87:0] state_in;
    reg [5:0] round_constant;

    wire [87:0] state_out;

    // Expected values
    reg [87:0] expected_addcounter;
    reg [87:0] expected_sbox;
    reg [87:0] expected_out;

    // Internal DUT signals
    wire [87:0] actual_addcounter;
    wire [87:0] actual_sbox;

    integer errors = 0;
    integer tests = 0;

    // DUT
    spongent_round dut (
        .state_in(state_in),
        .round_constant(round_constant),
        .state_out(state_out)
    );

    assign actual_addcounter = dut.state_after_addcounter;
    assign actual_sbox = dut.state_after_sbox;

    // ----------------------------------
    // Verification task
    // ----------------------------------

    task check_round;

        input [87:0] input_state;
        input [5:0] rc;
        input [87:0] ref_addcounter;
        input [87:0] ref_sbox;
        input [87:0] ref_out;

        begin

            tests = tests + 1;

            state_in = input_state;
            round_constant = rc;

            expected_addcounter = ref_addcounter;
            expected_sbox = ref_sbox;
            expected_out = ref_out;

            #10;

            $display("--------------------------------------");
            $display("TEST %0d | RC=%h", tests, rc);

            // Verify AddCounter
            if (actual_addcounter !== expected_addcounter) begin

                $display("FAIL: AddCounter");
                $display("Expected: %h", expected_addcounter);
                $display("Obtained: %h", actual_addcounter);

                errors = errors + 1;

            end
            else begin

                $display("PASS: AddCounter = %h", actual_addcounter);

            end

            // Verify SBox Layer
            if (actual_sbox !== expected_sbox) begin

                $display("FAIL: SBoxLayer");
                $display("Expected: %h", expected_sbox);
                $display("Obtained: %h", actual_sbox);

                errors = errors + 1;

            end
            else begin

                $display("PASS: SBoxLayer = %h", actual_sbox);

            end

            // Verify PLayer
            if (state_out !== expected_out) begin

                $display("FAIL: PLayer");
                $display("Expected: %h", expected_out);
                $display("Obtained: %h", state_out);

                errors = errors + 1;

            end
            else begin

                $display("PASS: PLayer = %h", state_out);

            end

        end

    endtask

    initial begin

        $display("======================================");
        $display("      SPONGENT-88 ROUND TESTBENCH");
        $display("======================================");

        // TEST 1: Initial state and round constant

        check_round(
            88'h0000000000000000000000,
            6'h05,
            88'hA000000000000000000005,
            88'h8EEEEEEEEEEEEEEEEEEEE1,
            88'hFFFFF9FFFFE7FFFF800001
        );

        // TEST 2: Non-zero input state

        check_round(
            88'h0123456789ABCDEF012345,
            6'h29,
            88'h9523456789ABCDEF01236C,
            88'hA1B0214F7A859C36EDB049,
            88'hA16CE40E572A9C3A196699
        );

        // TEST 3: All bits set

        check_round(
            88'hFFFFFFFFFFFFFFFFFFFFFF,
            6'h3F,
            88'h03FFFFFFFFFFFFFFFFFFC0,
            88'hE06666666666666666669E,
            88'h80000EFFFFDBFFFF400002
        );

        // TEST 4: Zero round constant

        check_round(
            88'h0123456789ABCDEF012345,
            6'h00,
            88'h0123456789ABCDEF012345,
            88'hEDB0214F7A859C36EDB021,
            88'hE16CE30E570A9C3A996699
        );

        // TEST 5: Zero state and zero round constant

        check_round(
            88'h0000000000000000000000,
            6'h00,
            88'h0000000000000000000000,
            88'hEEEEEEEEEEEEEEEEEEEEEE,
            88'hFFFFFFFFFFFFFFFFC00000
        );

        // TEST 6: Boundary bits

        check_round(
            88'h8000000000000000000001,
            6'h00,
            88'h8000000000000000000001,
            88'h7EEEEEEEEEEEEEEEEEEEED,
            88'h7FFFFFFFFFFFFFFFA00001
        );

        // TEST 7: Repeated pattern

        check_round(
            88'hAAAAAAAAAAAAAAAAAAAAAA,
            6'h15,
            88'h02AAAAAAAAAAAAAAAAAABF,
            88'hEB88888888888888888856,
            88'hFFFFF200003C0000500002
        );

        // TEST 8: Asymmetric input pattern

        check_round(
            88'h13579BDF2468ACE013579B,
            6'h20,
            88'h17579BDF2468ACE01357BB,
            88'hDF1FA5C6B247893ED01F55,
            88'hDA8D935CC6759D313D25AF
        );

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