`timescale 1ns / 1ps

module tb_spongent_top;

    parameter integer CLK_PERIOD_NS = 10000;

    reg clk;
    reg rst;
    reg start;

    // Message input interface
    reg [7:0] in_data;
    reg in_valid;
    reg in_last;
    reg [3:0] in_valid_bits;

    wire in_ready;

    // Hash output interface
    wire [87:0] hash_out;
    wire hash_valid;

    // Global status
    wire busy;
    wire done;

    // Verification signals
    reg [87:0] expected_hash;

    integer errors = 0;
    integer messages = 0;

    integer pad_blocks = 0;
    integer final_blocks = 0;
    integer permutation_count = 0;
    integer capture_count = 0;
    integer processing_cycles = 0;

    integer total_permutations = 0;
    integer total_processing_cycles = 0;

    time started_at;
    time elapsed_time;

    // ----------------------------------
    // DUT
    // ----------------------------------

    spongent_top dut (
        .clk(clk),
        .rst(rst),
        .start(start),

        .in_data(in_data),
        .in_valid(in_valid),
        .in_last(in_last),
        .in_valid_bits(in_valid_bits),
        .in_ready(in_ready),

        .hash_out(hash_out),
        .hash_valid(hash_valid),

        .busy(busy),
        .done(done)
    );

    // ----------------------------------
    // Clock generation: 100 kHz
    // ----------------------------------

    initial clk = 0;

    always #(CLK_PERIOD_NS / 2) clk = ~clk;

    // ----------------------------------
    // Internal operation monitor
    // ----------------------------------

    always @(posedge clk) begin

        if (rst) begin

            pad_blocks = 0;
            final_blocks = 0;
            permutation_count = 0;
            capture_count = 0;
            processing_cycles = 0;

        end
        else begin

            // Reset counters for each new message
            if (dut.squeeze_clear) begin

                pad_blocks = 0;
                final_blocks = 0;
                permutation_count = 0;
                capture_count = 0;
                processing_cycles = 0;

            end

            // Count accepted padded blocks
            if (dut.pad_valid && dut.pad_ready) begin

                pad_blocks = pad_blocks + 1;

                if (dut.pad_last)
                    final_blocks = final_blocks + 1;

            end

            // Count permutation requests
            if (dut.perm_start && !dut.perm_busy)
                permutation_count = permutation_count + 1;

            // Count actual permutation processing cycles
            if (dut.perm_busy)
                processing_cycles = processing_cycles + 1;

            // Count squeezing captures
            if (dut.squeeze_capture)
                capture_count = capture_count + 1;

        end

    end

    // ----------------------------------
    // Start a new message
    // ----------------------------------

    task begin_message;

        begin

            @(negedge clk);

            start = 1;

            in_data = 0;
            in_valid = 0;
            in_last = 0;
            in_valid_bits = 0;

            @(posedge clk);

            started_at = $time;

            #1;

            if ((busy !== 1'b1) ||
                (done !== 1'b0) ||
                (hash_valid !== 1'b0)) begin

                $display("FAIL: Message initialization");

                errors = errors + 1;

            end

            @(negedge clk);

            start = 0;

        end

    endtask

    // ----------------------------------
    // Send a message fragment
    // ----------------------------------

    task send_fragment;

        input [7:0] data;
        input [3:0] valid_bits;
        input last;

        reg accepted;

        begin

            @(negedge clk);

            in_data = data;
            in_valid_bits = valid_bits;
            in_last = last;
            in_valid = 1;

            accepted = 0;

            // Keep data stable until accepted
            while (!accepted) begin

                @(posedge clk);

                accepted = (in_ready === 1'b1);

            end

            @(negedge clk);

            in_valid = 0;
            in_last = 0;
            in_valid_bits = 0;

        end

    endtask

    // ----------------------------------
    // Verify completed hash
    // ----------------------------------

    task check_hash;

        input [87:0] reference_hash;
        input [31:0] expected_blocks;

        begin

            expected_hash = reference_hash;

            // Wait for hash completion
            @(posedge done);

            elapsed_time = $time - started_at;

            #1;

            messages = messages + 1;

            // Verify hash and global status
            if ((hash_out !== expected_hash) ||
                (hash_valid !== 1'b1) ||
                (busy !== 1'b0)) begin

                $display("FAIL: Hash verification");
                $display("Expected: %h", expected_hash);
                $display("Obtained: %h", hash_out);

                errors = errors + 1;

            end
            else begin

                $display("PASS: Hash verification");
                $display("Expected: %h", expected_hash);
                $display("Obtained: %h", hash_out);

            end

            // Verify operation counts
            if ((pad_blocks != expected_blocks) ||
                (final_blocks != 1) ||
                (permutation_count != expected_blocks + 10) ||
                (capture_count != 11) ||
                (processing_cycles !=
                 (expected_blocks + 10) * 990)) begin

                $display("FAIL: Operation counts");

                errors = errors + 1;

            end
            else begin

                $display("PASS: Operation counts");

            end

            $display("Padded blocks:        %0d", pad_blocks);
            $display("Permutations:         %0d", permutation_count);
            $display("Squeezing captures:   %0d", capture_count);
            $display("Processing cycles:    %0d", processing_cycles);
            $display("Hash latency:         %0d ns", elapsed_time);

            total_permutations =
                total_permutations + permutation_count;

            total_processing_cycles =
                total_processing_cycles + processing_cycles;

            // Verify hash retention after done pulse
            @(posedge clk);
            #1;

            if ((done !== 1'b0) ||
                (hash_valid !== 1'b1) ||
                (hash_out !== expected_hash)) begin

                $display("FAIL: Hash retention");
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

        in_data = 0;
        in_valid = 0;
        in_last = 0;
        in_valid_bits = 0;

        $display("======================================");
        $display("    SPONGENT-88 COMPLETE TESTBENCH");
        $display("======================================");

        // Verify reset
        @(posedge clk);
        #1;

        if ((busy !== 1'b0) ||
            (done !== 1'b0) ||
            (hash_valid !== 1'b0)) begin

            $display("FAIL: Reset");
            errors = errors + 1;

        end
        else begin

            $display("PASS: Reset");

        end

        @(negedge clk);

        rst = 0;

        // ----------------------------------
        // TEST 1: Empty message
        // ----------------------------------

        $display("--------------------------------------");
        $display("TEST 1: Empty message");

        begin_message();

        send_fragment(8'h00, 4'd0, 1);

        check_hash(
            88'hA0C6C93510FE871F385A7F,
            1
        );

        // ----------------------------------
        // TEST 2: "A"
        // ----------------------------------

        $display("--------------------------------------");
        $display("TEST 2: A");

        begin_message();

        send_fragment(8'h41, 4'd8, 1);

        check_hash(
            88'h6607AA3B8A54B27B6BD1B7,
            2
        );

        // ----------------------------------
        // TEST 3: "ABC"
        // ----------------------------------

        $display("--------------------------------------");
        $display("TEST 3: ABC");

        begin_message();

        send_fragment(8'h41, 4'd8, 0);
        send_fragment(8'h42, 4'd8, 0);
        send_fragment(8'h43, 4'd8, 1);

        check_hash(
            88'hA499952C009C46455E8C33,
            4
        );

        // ----------------------------------
        // TEST 4: "hello"
        // ----------------------------------

        $display("--------------------------------------");
        $display("TEST 4: hello");

        begin_message();

        send_fragment(8'h68, 4'd8, 0);
        send_fragment(8'h65, 4'd8, 0);
        send_fragment(8'h6C, 4'd8, 0);
        send_fragment(8'h6C, 4'd8, 0);
        send_fragment(8'h6F, 4'd8, 1);

        check_hash(
            88'h4206D5F6D7252559B5FAD8,
            6
        );

        // ----------------------------------
        // TEST 5: Non-byte-aligned message
        // Message = 101 (3 bits)
        // ----------------------------------

        $display("--------------------------------------");
        $display("TEST 5: Three-bit message 101");

        begin_message();

        send_fragment(8'hA0, 4'd3, 1);

        check_hash(
            88'h9519AEC8A075EDA55158EC,
            1
        );

        // ----------------------------------
        // TEST 6: ISO/IEC 29192-5 vector
        // "Sponge + Present = Spongent"
        // ----------------------------------

        $display("--------------------------------------");
        $display("TEST 6: ISO reference vector");

        begin_message();

        send_fragment("S", 4'd8, 0);
        send_fragment("p", 4'd8, 0);
        send_fragment("o", 4'd8, 0);
        send_fragment("n", 4'd8, 0);
        send_fragment("g", 4'd8, 0);
        send_fragment("e", 4'd8, 0);

        send_fragment(" ", 4'd8, 0);
        send_fragment("+", 4'd8, 0);
        send_fragment(" ", 4'd8, 0);

        send_fragment("P", 4'd8, 0);
        send_fragment("r", 4'd8, 0);
        send_fragment("e", 4'd8, 0);
        send_fragment("s", 4'd8, 0);
        send_fragment("e", 4'd8, 0);
        send_fragment("n", 4'd8, 0);
        send_fragment("t", 4'd8, 0);

        send_fragment(" ", 4'd8, 0);
        send_fragment("=", 4'd8, 0);
        send_fragment(" ", 4'd8, 0);

        send_fragment("S", 4'd8, 0);
        send_fragment("p", 4'd8, 0);
        send_fragment("o", 4'd8, 0);
        send_fragment("n", 4'd8, 0);
        send_fragment("g", 4'd8, 0);
        send_fragment("e", 4'd8, 0);
        send_fragment("n", 4'd8, 0);
        send_fragment("t", 4'd8, 1);

        check_hash(
            88'h69971BF96DEF95BFC46822,
            28
        );

        // ----------------------------------
        // Verify total operation counts
        // ----------------------------------

        if ((messages != 6) ||
            (total_permutations != 102) ||
            (total_processing_cycles != 100980)) begin

            $display("FAIL: Global operation counts");

            errors = errors + 1;

        end

        // ----------------------------------
        // FINAL RESULT
        // ----------------------------------

        $display("======================================");
        $display("Total messages: %0d", messages);

        $display("Total permutations: %0d",
                 total_permutations);

        $display("Total processing cycles: %0d",
                 total_processing_cycles);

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

        #(130000 * CLK_PERIOD_NS);

        $display("FAIL: Simulation timeout");

        $finish;

    end

endmodule