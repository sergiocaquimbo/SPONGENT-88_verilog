`timescale 1ns / 1ps

module tb_spongent_state_register;

    parameter integer CLK_PERIOD_NS = 10000;

    reg clk;
    reg rst;
    reg load;
    reg shift_en;

    reg [87:0] state_in;
    reg [3:0] nibble_in;

    wire [87:0] state_out;
    wire [3:0] nibble_out;

    reg [87:0] expected_state;
    reg [87:0] previous_state;

    integer errors = 0;
    integer tests = 0;

    // DUT
    spongent_state_register dut (
        .clk(clk),
        .rst(rst),
        .load(load),
        .shift_en(shift_en),
        .state_in(state_in),
        .nibble_in(nibble_in),
        .state_out(state_out),
        .nibble_out(nibble_out)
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
        input load_value;
        input shift_value;
        input [87:0] parallel_data;
        input [3:0] serial_data;
        input [87:0] reference_state;

        begin

            // Change inputs on falling edge
            @(negedge clk);

            tests = tests + 1;

            previous_state = state_out;

            rst = reset_value;
            load = load_value;
            shift_en = shift_value;

            state_in = parallel_data;
            nibble_in = serial_data;

            expected_state = reference_state;

            // Verify synchronous behavior
            #1;

            if (state_out !== previous_state) begin

                $display("FAIL: State changed before rising edge");
                errors = errors + 1;

            end

            // Wait for register update
            @(posedge clk);
            #1;

            // Verify state and output nibble
            if ((state_out !== expected_state) ||
                (nibble_out !== expected_state[3:0])) begin

                $display("FAIL: Test %0d", tests);
                $display("Expected state: %h", expected_state);
                $display("Obtained state: %h", state_out);
                $display("Expected nibble: %h", expected_state[3:0]);
                $display("Obtained nibble: %h", nibble_out);

                errors = errors + 1;

            end
            else begin

                $display("PASS: Test %02d | State=%h | Nibble=%h",
                         tests, state_out, nibble_out);

            end

        end

    endtask

    initial begin

        rst = 1;
        load = 0;
        shift_en = 0;

        state_in = 88'b0;
        nibble_in = 4'b0;

        $display("======================================");
        $display("  SPONGENT-88 STATE REGISTER TESTBENCH");
        $display("======================================");

        // ----------------------------------
        // TEST 1: Reset priority
        // ----------------------------------

        check_cycle(1, 1, 1,
                    88'hFFFFFFFFFFFFFFFFFFFFFF,
                    4'hF,
                    88'h0);

        // ----------------------------------
        // TEST 2: Parallel load
        // ----------------------------------

        check_cycle(0, 1, 0,
                    88'hFEDCBA9876543210ABCDEF,
                    4'h0,
                    88'hFEDCBA9876543210ABCDEF);

        // ----------------------------------
        // TEST 3: Hold state
        // ----------------------------------

        check_cycle(0, 0, 0,
                    88'hFFFFFFFFFFFFFFFFFFFFFF,
                    4'hF,
                    88'hFEDCBA9876543210ABCDEF);

        // ----------------------------------
        // TEST 4: Load priority over shift
        // ----------------------------------

        check_cycle(0, 1, 1,
                    88'h0123456789ABCDEF012345,
                    4'hF,
                    88'h0123456789ABCDEF012345);

        // ----------------------------------
        // TESTS 5-26: 22 serial shifts
        // ----------------------------------

        check_cycle(0, 0, 1, 88'h0, 4'h0, 88'h00123456789ABCDEF01234);
        check_cycle(0, 0, 1, 88'h0, 4'h1, 88'h100123456789ABCDEF0123);
        check_cycle(0, 0, 1, 88'h0, 4'h2, 88'h2100123456789ABCDEF012);
        check_cycle(0, 0, 1, 88'h0, 4'h3, 88'h32100123456789ABCDEF01);
        check_cycle(0, 0, 1, 88'h0, 4'h4, 88'h432100123456789ABCDEF0);
        check_cycle(0, 0, 1, 88'h0, 4'h5, 88'h5432100123456789ABCDEF);
        check_cycle(0, 0, 1, 88'h0, 4'h6, 88'h65432100123456789ABCDE);
        check_cycle(0, 0, 1, 88'h0, 4'h7, 88'h765432100123456789ABCD);
        check_cycle(0, 0, 1, 88'h0, 4'h8, 88'h8765432100123456789ABC);
        check_cycle(0, 0, 1, 88'h0, 4'h9, 88'h98765432100123456789AB);
        check_cycle(0, 0, 1, 88'h0, 4'hA, 88'hA98765432100123456789A);
        check_cycle(0, 0, 1, 88'h0, 4'hB, 88'hBA98765432100123456789);
        check_cycle(0, 0, 1, 88'h0, 4'hC, 88'hCBA9876543210012345678);
        check_cycle(0, 0, 1, 88'h0, 4'hD, 88'hDCBA987654321001234567);
        check_cycle(0, 0, 1, 88'h0, 4'hE, 88'hEDCBA98765432100123456);
        check_cycle(0, 0, 1, 88'h0, 4'hF, 88'hFEDCBA9876543210012345);
        check_cycle(0, 0, 1, 88'h0, 4'h0, 88'h0FEDCBA987654321001234);
        check_cycle(0, 0, 1, 88'h0, 4'h1, 88'h10FEDCBA98765432100123);
        check_cycle(0, 0, 1, 88'h0, 4'h2, 88'h210FEDCBA9876543210012);
        check_cycle(0, 0, 1, 88'h0, 4'h3, 88'h3210FEDCBA987654321001);
        check_cycle(0, 0, 1, 88'h0, 4'h4, 88'h43210FEDCBA98765432100);
        check_cycle(0, 0, 1, 88'h0, 4'h5, 88'h543210FEDCBA9876543210);

        // ----------------------------------
        // TEST 27: Hold after serial shifts
        // ----------------------------------

        check_cycle(0, 0, 0,
                    88'h0,
                    4'hF,
                    88'h543210FEDCBA9876543210);

        // ----------------------------------
        // TEST 28: Final synchronous reset
        // ----------------------------------

        check_cycle(1, 1, 1,
                    88'hFFFFFFFFFFFFFFFFFFFFFF,
                    4'hF,
                    88'h0);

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