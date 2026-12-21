`timescale 1ns / 1ps

module tb_spongent_absorbing;

    reg [87:0] state_in;
    reg [7:0] block_in;

    wire [87:0] state_out;

    reg [87:0] expected_state;

    integer i;
    integer tests = 0;
    integer errors = 0;

    // ----------------------------------
    // DUT
    // ----------------------------------

    spongent_absorbing dut (
        .state_in(state_in),
        .block_in(block_in),
        .state_out(state_out)
    );

    // ----------------------------------
    // Verification task
    // ----------------------------------

    task check;

        input [87:0] initial_state;
        input [7:0] message_block;
        input [87:0] reference_state;

        begin

            tests = tests + 1;

            state_in = initial_state;
            block_in = message_block;
            expected_state = reference_state;

            #10;

            if (state_out !== expected_state) begin

                $display("FAIL: Test %0d", tests);
                $display("State_in: %h", state_in);
                $display("Block_in: %h", block_in);
                $display("Expected: %h", expected_state);
                $display("Obtained: %h", state_out);

                errors = errors + 1;

            end
            else begin

                $display("PASS: Test %02d | Block=%h | State=%h",
                         tests, block_in, state_out);

            end

        end

    endtask

    // ----------------------------------
    // Test sequence
    // ----------------------------------

    initial begin

        $display("======================================");
        $display("   SPONGENT-88 ABSORBING TESTBENCH");
        $display("======================================");

        // TEST 1: Zero state and zero block

        check(
            88'h0000000000000000000000,
            8'h00,
            88'h0000000000000000000000
        );

        // TEST 2: Zero initial state

        check(
            88'h0000000000000000000000,
            8'hA5,
            88'h00000000000000000000A5
        );

        // TEST 3: Non-zero state and block

        check(
            88'h0123456789ABCDEF012345,
            8'hA5,
            88'h0123456789ABCDEF0123E0
        );

        // TEST 4: All bits set

        check(
            88'hFFFFFFFFFFFFFFFFFFFFFF,
            8'hFF,
            88'hFFFFFFFFFFFFFFFFFFFF00
        );

        // TEST 5: Zero input block

        check(
            88'h0123456789ABCDEF012345,
            8'h00,
            88'h0123456789ABCDEF012345
        );

        // TEST 6: Boundary bits

        check(
            88'h8000000000000000000080,
            8'hFF,
            88'h800000000000000000007F
        );

        // ----------------------------------
        // TEST 7: Exhaustive block verification
        // ----------------------------------

        $display("--------------------------------------");
        $display("Testing all 256 input blocks");

        for (i = 0; i < 256; i = i + 1) begin

            state_in = 88'h0123456789ABCDEF012345;
            block_in = i[7:0];

            #10;

            tests = tests + 1;

            // Verify preservation of capacity bits
            if (state_out[87:8] !== state_in[87:8]) begin

                $display("FAIL: Capacity modified | Block=%h",
                         block_in);

                errors = errors + 1;

            end

            // Verify XOR reversibility in rate bits
            if ((state_out[7:0] ^ block_in) !==
                state_in[7:0]) begin

                $display("FAIL: Rate mismatch | Block=%h",
                         block_in);

                errors = errors + 1;

            end

        end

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