`timescale 1ns / 1ps

module tb_spongent_padding;

    parameter integer CLK_PERIOD_NS = 10000;

    reg clk;
    reg rst;

    // Input interface
    reg [7:0] in_data;
    reg in_valid;
    reg in_last;
    reg [3:0] in_valid_bits;

    wire in_ready;

    // Output interface
    wire [7:0] out_data;
    wire out_valid;
    wire out_last;

    reg out_ready;

    // Verification signals
    reg [7:0] expected_data;
    reg expected_in_ready;
    reg expected_out_valid;
    reg expected_out_last;

    integer tests = 0;
    integer errors = 0;
    integer input_transfers = 0;
    integer output_transfers = 0;

    // ----------------------------------
    // DUT
    // ----------------------------------

    spongent_padding dut (
        .clk(clk),
        .rst(rst),
        .in_data(in_data),
        .in_valid(in_valid),
        .in_last(in_last),
        .in_valid_bits(in_valid_bits),
        .in_ready(in_ready),
        .out_data(out_data),
        .out_valid(out_valid),
        .out_last(out_last),
        .out_ready(out_ready)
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
        input [7:0] data;
        input valid;
        input last;
        input [3:0] valid_bits;
        input ready;

        input ref_in_ready;
        input ref_out_valid;
        input ref_out_last;
        input [7:0] ref_data;

        begin

            @(negedge clk);

            tests = tests + 1;

            rst = reset_value;
            in_data = data;
            in_valid = valid;
            in_last = last;
            in_valid_bits = valid_bits;
            out_ready = ready;

            expected_in_ready = ref_in_ready;
            expected_out_valid = ref_out_valid;
            expected_out_last = ref_out_last;
            expected_data = ref_data;

            // Allow combinational logic to settle
            #1;

            // Verify output interface
            if ((in_ready !== expected_in_ready) ||
                (out_valid !== expected_out_valid) ||
                (out_last !== expected_out_last) ||
                (expected_out_valid &&
                 out_data !== expected_data)) begin

                $display("FAIL: Test %0d", tests);

                $display("Expected: READY=%b VALID=%b LAST=%b DATA=%h",
                         expected_in_ready,
                         expected_out_valid,
                         expected_out_last,
                         expected_data);

                $display("Obtained: READY=%b VALID=%b LAST=%b DATA=%h",
                         in_ready,
                         out_valid,
                         out_last,
                         out_data);

                errors = errors + 1;

            end
            else begin

                $display("PASS: Test %02d | DATA=%h VALID=%b LAST=%b READY=%b",
                         tests,
                         out_data,
                         out_valid,
                         out_last,
                         in_ready);

            end

            // Count transfers using pre-edge signals
            if (in_valid && in_ready)
                input_transfers = input_transfers + 1;

            if (out_valid && out_ready)
                output_transfers = output_transfers + 1;

            // Allow sequential logic to update
            @(posedge clk);
            #1;

        end

    endtask

    // ----------------------------------
    // Test sequence
    // ----------------------------------

    initial begin

        rst = 1;

        in_data = 0;
        in_valid = 0;
        in_last = 0;
        in_valid_bits = 0;
        out_ready = 0;

        $display("======================================");
        $display("    SPONGENT-88 PADDING TESTBENCH");
        $display("======================================");

        // TEST 1: Reset
        check_cycle(1, 8'h00, 0, 0, 4'd0, 1,
                       0, 0, 0, 8'h00);

        // TEST 2: Idle
        check_cycle(0, 8'h00, 0, 0, 4'd0, 1,
                       1, 0, 0, 8'h00);

        // ----------------------------------
        // TESTS 3-10: Partial blocks (0-7 bits)
        // ----------------------------------

        // Empty message
        check_cycle(0, 8'hA4, 1, 1, 4'd0, 1,
                       1, 1, 1, 8'h80);

        // 1 valid bit
        check_cycle(0, 8'hA4, 1, 1, 4'd1, 1,
                       1, 1, 1, 8'hC0);

        // 2 valid bits
        check_cycle(0, 8'hA4, 1, 1, 4'd2, 1,
                       1, 1, 1, 8'hA0);

        // 3 valid bits
        check_cycle(0, 8'hA4, 1, 1, 4'd3, 1,
                       1, 1, 1, 8'hB0);

        // 4 valid bits
        check_cycle(0, 8'hA4, 1, 1, 4'd4, 1,
                       1, 1, 1, 8'hA8);

        // 5 valid bits
        check_cycle(0, 8'hA4, 1, 1, 4'd5, 1,
                       1, 1, 1, 8'hA4);

        // 6 valid bits
        check_cycle(0, 8'hA4, 1, 1, 4'd6, 1,
                       1, 1, 1, 8'hA6);

        // 7 valid bits
        check_cycle(0, 8'hA4, 1, 1, 4'd7, 1,
                       1, 1, 1, 8'hA5);

        // ----------------------------------
        // TESTS 11-12: Complete final byte
        // ----------------------------------

        check_cycle(0, 8'h41, 1, 1, 4'd8, 1,
                       1, 1, 0, 8'h41);

        // Additional padding block
        check_cycle(0, 8'h00, 0, 0, 4'd0, 1,
                       0, 1, 1, 8'h80);

        // ----------------------------------
        // TESTS 13-16: Multiple bytes ("ABC")
        // ----------------------------------

        check_cycle(0, 8'h41, 1, 0, 4'd8, 1,
                       1, 1, 0, 8'h41);

        check_cycle(0, 8'h42, 1, 0, 4'd8, 1,
                       1, 1, 0, 8'h42);

        check_cycle(0, 8'h43, 1, 1, 4'd8, 1,
                       1, 1, 0, 8'h43);

        check_cycle(0, 8'h00, 0, 0, 4'd0, 1,
                       0, 1, 1, 8'h80);

        // ----------------------------------
        // TESTS 17-19: Partial block stalled
        // ----------------------------------

        check_cycle(0, 8'hA4, 1, 1, 4'd3, 0,
                       0, 1, 1, 8'hB0);

        check_cycle(0, 8'hA4, 1, 1, 4'd3, 0,
                       0, 1, 1, 8'hB0);

        check_cycle(0, 8'hA4, 1, 1, 4'd3, 1,
                       1, 1, 1, 8'hB0);

        // ----------------------------------
        // TESTS 20-22: Complete byte stalled
        // ----------------------------------

        check_cycle(0, 8'h5A, 1, 1, 4'd8, 0,
                       0, 1, 0, 8'h5A);

        check_cycle(0, 8'h5A, 1, 1, 4'd8, 0,
                       0, 1, 0, 8'h5A);

        check_cycle(0, 8'h5A, 1, 1, 4'd8, 1,
                       1, 1, 0, 8'h5A);

        // ----------------------------------
        // TESTS 23-25: Pending padding stalled
        // ----------------------------------

        // Present new data while padding is pending
        check_cycle(0, 8'h33, 1, 1, 4'd8, 0,
                       0, 1, 1, 8'h80);

        check_cycle(0, 8'h33, 1, 1, 4'd8, 0,
                       0, 1, 1, 8'h80);

        // Accept the pending padding
        check_cycle(0, 8'h33, 1, 1, 4'd8, 1,
                       0, 1, 1, 8'h80);

        // ----------------------------------
        // TESTS 26-27: Accept next message
        // ----------------------------------

        check_cycle(0, 8'h33, 1, 1, 4'd8, 1,
                       1, 1, 0, 8'h33);

        check_cycle(0, 8'h00, 0, 0, 4'd0, 1,
                       0, 1, 1, 8'h80);

        // ----------------------------------
        // TESTS 28-30: Reset pending padding
        // ----------------------------------

        check_cycle(0, 8'h55, 1, 1, 4'd8, 1,
                       1, 1, 0, 8'h55);

        // Reset before additional padding is sent
        check_cycle(1, 8'h00, 0, 0, 4'd0, 1,
                       0, 0, 0, 8'h00);

        // Verify idle state after reset
        check_cycle(0, 8'h00, 0, 0, 4'd0, 1,
                       1, 0, 0, 8'h00);

        // ----------------------------------
        // Verify total transfers
        // ----------------------------------

        if ((input_transfers != 16) ||
            (output_transfers != 20)) begin

            $display("FAIL: Unexpected transfer count");

            errors = errors + 1;

        end

        // ----------------------------------
        // FINAL RESULT
        // ----------------------------------

        $display("======================================");
        $display("Total tests: %0d", tests);
        $display("Input transfers: %0d", input_transfers);
        $display("Output transfers: %0d", output_transfers);

        if (errors == 0)
            $display("RESULTADO: TODOS LOS TESTS PASARON");
        else
            $display("RESULTADO: %0d ERRORES", errors);

        $display("======================================");

        $finish;

    end

endmodule