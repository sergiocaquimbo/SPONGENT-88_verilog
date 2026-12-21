`timescale 1ns / 1ps

module tb_spongent_datapath;

    parameter integer CLK_PERIOD_NS = 10000;

    reg clk;
    reg rst;
    reg load_state;
    reg step;

    reg [4:0] nibble_index;
    reg [5:0] round_constant;
    reg [87:0] state_in;

    wire [87:0] state_out;
    wire [87:0] reference_out;

    reg [87:0] expected_state;

    integer errors = 0;
    integer rounds = 0;
    integer total_steps = 0;

    // ----------------------------------
    // Serial datapath (DUT)
    // ----------------------------------

    spongent_datapath dut (
        .clk(clk),
        .rst(rst),
        .load_state(load_state),
        .step(step),
        .nibble_index(nibble_index),
        .round_constant(round_constant),
        .state_in(state_in),
        .state_out(state_out)
    );

    // ----------------------------------
    // Parallel reference model
    // ----------------------------------

    spongent_round reference_inst (
        .state_in(state_in),
        .round_constant(round_constant),
        .state_out(reference_out)
    );

    // ----------------------------------
    // Clock generation: 100 kHz
    // ----------------------------------

    initial clk = 0;

    always #(CLK_PERIOD_NS / 2) clk = ~clk;

    // ----------------------------------
    // Round verification task
    // ----------------------------------

    task check_round;

        input [87:0] initial_state;
        input [5:0] rc;
        input [87:0] golden_state;

        input do_load;
        input insert_stall;

        integer i;
        reg [87:0] held_state;

        begin

            rounds = rounds + 1;

            $display("--------------------------------------");
            $display("ROUND TEST %0d | RC=%h", rounds, rc);

            // Prepare initial state
            @(negedge clk);

            rst = 0;
            load_state = do_load;
            step = 0;

            state_in = initial_state;
            round_constant = rc;
            nibble_index = 0;

            @(posedge clk);
            #1;

            // Verify initial register state
            if (state_out !== initial_state) begin

                $display("FAIL: Initial state");
                $display("Expected: %h", initial_state);
                $display("Obtained: %h", state_out);

                errors = errors + 1;

            end

            // Verify parallel reference
            expected_state = reference_out;

            if (expected_state !== golden_state) begin

                $display("FAIL: Parallel reference");
                $display("Golden: %h", golden_state);
                $display("Reference: %h", expected_state);

                errors = errors + 1;

            end

            // ----------------------------------
            // Serial processing: 22 cycles
            // ----------------------------------

            for (i = 0; i < 22; i = i + 1) begin

                @(negedge clk);

                load_state = 0;
                step = 1;
                nibble_index = i[4:0];

                // Optional stall at nibble 10
                if (insert_stall &&
                    nibble_index == 5'd10) begin

                    step = 0;

                    held_state = state_out;

                    @(posedge clk);
                    #1;

                    if (state_out !== held_state) begin

                        $display("FAIL: State changed during stall");

                        errors = errors + 1;

                    end
                    else begin

                        $display("PASS: State retained during stall");

                    end

                    @(negedge clk);

                    step = 1;

                end

                @(posedge clk);
                #1;

                total_steps = total_steps + 1;

            end

            // ----------------------------------
            // Verify final state after 22 cycles
            // ----------------------------------

            if ((state_out !== expected_state) ||
                (state_out !== golden_state)) begin

                $display("FAIL: Serial round");
                $display("Parallel: %h", expected_state);
                $display("Golden:   %h", golden_state);
                $display("Serial:   %h", state_out);

                errors = errors + 1;

            end
            else begin

                $display("PASS: Serial round after 22 cycles");
                $display("Parallel: %h", expected_state);
                $display("Serial:   %h", state_out);

            end

            // Disable processing and verify hold
            @(negedge clk);

            step = 0;
            load_state = 0;

            held_state = state_out;

            @(posedge clk);
            #1;

            if (state_out !== held_state) begin

                $display("FAIL: State not retained after round");

                errors = errors + 1;

            end

        end

    endtask

    // ----------------------------------
    // Test sequence
    // ----------------------------------

    initial begin

        rst = 1;
        load_state = 0;
        step = 0;

        nibble_index = 0;
        round_constant = 0;
        state_in = 0;

        $display("======================================");
        $display("   SPONGENT-88 SERIAL DATAPATH TEST");
        $display("======================================");

        // Verify reset
        @(posedge clk);
        #1;

        if (state_out !== 88'b0) begin

            $display("FAIL: Reset");
            errors = errors + 1;

        end
        else begin

            $display("PASS: Reset");

        end

        // TEST 1: First SPONGENT round
        check_round(
            88'h0000000000000000000000,
            6'h05,
            88'hFFFFF9FFFFE7FFFF800001,
            1'b1,
            1'b0
        );

        // TEST 2: Consecutive round without reloading
        check_round(
            88'hFFFFF9FFFFE7FFFF800001,
            6'h0A,
            88'h841079EF7FF7FFFF800C21,
            1'b0,
            1'b0
        );

        // TEST 3: Non-zero state with stall
        check_round(
            88'h0123456789ABCDEF012345,
            6'h29,
            88'hA16CE40E572A9C3A196699,
            1'b1,
            1'b1
        );

        // TEST 4: All bits set
        check_round(
            88'hFFFFFFFFFFFFFFFFFFFFFF,
            6'h3F,
            88'h80000EFFFFDBFFFF400002,
            1'b1,
            1'b0
        );

        // TEST 5: Zero round constant
        check_round(
            88'h0123456789ABCDEF012345,
            6'h00,
            88'hE16CE30E570A9C3A996699,
            1'b1,
            1'b0
        );

        // TEST 6: Zero state and constant
        check_round(
            88'h0000000000000000000000,
            6'h00,
            88'hFFFFFFFFFFFFFFFFC00000,
            1'b1,
            1'b0
        );

        // TEST 7: Boundary bits
        check_round(
            88'h8000000000000000000001,
            6'h00,
            88'h7FFFFFFFFFFFFFFFA00001,
            1'b1,
            1'b0
        );

        // TEST 8: Repeated pattern
        check_round(
            88'hAAAAAAAAAAAAAAAAAAAAAA,
            6'h15,
            88'hFFFFF200003C0000500002,
            1'b1,
            1'b0
        );

        // TEST 9: Asymmetric pattern
        check_round(
            88'h13579BDF2468ACE013579B,
            6'h20,
            88'hDA8D935CC6759D313D25AF,
            1'b1,
            1'b0
        );

        // ----------------------------------
        // Final result
        // ----------------------------------

        $display("======================================");
        $display("Total rounds: %0d", rounds);
        $display("Total processing cycles: %0d", total_steps);

        if (errors == 0)
            $display("RESULTADO: TODOS LOS TESTS PASARON");
        else
            $display("RESULTADO: %0d ERRORES", errors);

        $display("======================================");

        $finish;

    end

endmodule