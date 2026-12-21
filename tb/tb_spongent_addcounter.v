`timescale 1ns / 1ps

module tb_spongent_addcounter;

    reg [87:0] state_in;
    reg [5:0] round_constant;

    wire [87:0] state_out;

    reg [87:0] expected;

    integer i;
    integer errors = 0;

    // DUT
    spongent_addcounter dut (
        .state_in(state_in),
        .round_constant(round_constant),
        .state_out(state_out)
    );

    // Verification task
    task check;
        input [87:0] state;
        input [5:0] constant;
        input [87:0] expected_out;

        begin

            state_in = state;
            round_constant = constant;

            #10;

            if (state_out !== expected_out) begin

                $display("FAIL: RC=%h Expected=%h Obtained=%h",
                         constant, expected_out, state_out);

                errors = errors + 1;

            end
            else begin

                $display("PASS: RC=%h State_out=%h",
                         constant, state_out);

            end
        end
    endtask

    initial begin

        $display("======================================");
        $display("    SPONGENT-88 ADDCOUNTER TESTBENCH");
        $display("======================================");

        // ----------------------------------
        // TEST 1: Initial round constant
        // ----------------------------------

        check(88'h0,
              6'h05,
              88'hA000000000000000000005);

        // ----------------------------------
        // TEST 2: Non-zero input state
        // ----------------------------------

        check(88'h0123456789ABCDEF012345,
              6'h29,
              88'h9523456789ABCDEF01236C);

        // ----------------------------------
        // TEST 3: All bits set
        // ----------------------------------

        check(88'hFFFFFFFFFFFFFFFFFFFFFF,
              6'h3F,
              88'h03FFFFFFFFFFFFFFFFFFC0);

        // ----------------------------------
        // TEST 4: Zero round constant
        // ----------------------------------

        check(88'h0123456789ABCDEF012345,
              6'h00,
              88'h0123456789ABCDEF012345);

        // ----------------------------------
        // TEST 5: LSB position
        // ----------------------------------

        check(88'h0,
              6'h01,
              88'h8000000000000000000001);

        // ----------------------------------
        // TEST 6: MSB position
        // ----------------------------------

        check(88'h0,
              6'h20,
              88'h0400000000000000000020);

        // ----------------------------------
        // TEST 7: All possible round constants
        // ----------------------------------

        for (i = 0; i < 64; i = i + 1) begin

            round_constant = i[5:0];

            expected = 88'h0123456789ABCDEF012345;

            if (round_constant[0])
                expected = expected ^
                           88'h8000000000000000000001;

            if (round_constant[1])
                expected = expected ^
                           88'h4000000000000000000002;

            if (round_constant[2])
                expected = expected ^
                           88'h2000000000000000000004;

            if (round_constant[3])
                expected = expected ^
                           88'h1000000000000000000008;

            if (round_constant[4])
                expected = expected ^
                           88'h0800000000000000000010;

            if (round_constant[5])
                expected = expected ^
                           88'h0400000000000000000020;

            check(88'h0123456789ABCDEF012345,
                  round_constant,
                  expected);

        end

        // ----------------------------------
        // FINAL RESULT
        // ----------------------------------

        $display("======================================");

        if (errors == 0)
            $display("RESULTADO: TODOS LOS TESTS PASARON");
        else
            $display("RESULTADO: %0d ERRORES", errors);

        $display("======================================");

        $finish;

    end

endmodule