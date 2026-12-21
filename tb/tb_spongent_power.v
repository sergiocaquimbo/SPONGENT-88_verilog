`timescale 1ns / 1ps

module tb_spongent_power;

    parameter integer CLK_PERIOD_NS = 10000;

    reg clk = 0;
    reg rst;
    reg start;

    reg [7:0] in_data;
    reg in_valid;
    reg in_last;
    reg [3:0] in_valid_bits;

    wire in_ready;

    wire [87:0] hash_out;
    wire hash_valid;

    wire busy;
    wire done;

    integer errors = 0;
    integer messages = 0;
    integer i;

    time started_at;
    time elapsed_time;

    reg [215:0] iso_message =
        "Sponge + Present = Spongent";

    // DUT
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

    // Clock: 100 kHz
    always #(CLK_PERIOD_NS / 2) clk = ~clk;

    // Start a new message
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

            @(negedge clk);
            start = 0;
        end
    endtask

    // Send data using valid/ready handshake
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

    // Verify hash output
    task check_hash;

        input [87:0] expected;

        begin
            @(posedge done);

            elapsed_time = $time - started_at;

            #1;

            messages = messages + 1;

            if ((hash_out !== expected) ||
                (hash_valid !== 1'b1) ||
                (busy !== 1'b0)) begin

                errors = errors + 1;

                $display("FAIL: Hash verification");
            end
            else begin

                $display("PASS: Hash verification");
            end

            $display("Expected: %h", expected);
            $display("Obtained: %h", hash_out);
            $display("Latency: %0d ns", elapsed_time);

            @(posedge clk);
            #1;
        end

    endtask

    // Main test sequence
    initial begin

        rst = 1;
        start = 0;

        in_data = 0;
        in_valid = 0;
        in_last = 0;
        in_valid_bits = 0;

        $display("======================================");
        $display(" SPONGENT-88 GATE-LEVEL POWER TEST");
        $display("======================================");

        // Allow global startup reset to complete
        repeat (25) @(posedge clk);

        #1;

        if ((busy !== 1'b0) ||
            (done !== 1'b0) ||
            (hash_valid !== 1'b0)) begin

            errors = errors + 1;
            $display("FAIL: Reset");
        end
        else begin
            $display("PASS: Reset");
        end

        @(negedge clk);
        rst = 0;

        // TEST 1: Empty message
        $display("TEST 1: Empty message");

        begin_message();

        send_fragment(8'h00, 4'd0, 1);

        check_hash(88'hA0C6C93510FE871F385A7F);

        // TEST 2: A
        $display("TEST 2: A");

        begin_message();

        send_fragment(8'h41, 4'd8, 1);

        check_hash(88'h6607AA3B8A54B27B6BD1B7);

        // TEST 3: ABC
        $display("TEST 3: ABC");

        begin_message();

        send_fragment(8'h41, 4'd8, 0);
        send_fragment(8'h42, 4'd8, 0);
        send_fragment(8'h43, 4'd8, 1);

        check_hash(88'hA499952C009C46455E8C33);

        // TEST 4: hello
        $display("TEST 4: hello");

        begin_message();

        send_fragment(8'h68, 4'd8, 0);
        send_fragment(8'h65, 4'd8, 0);
        send_fragment(8'h6C, 4'd8, 0);
        send_fragment(8'h6C, 4'd8, 0);
        send_fragment(8'h6F, 4'd8, 1);

        check_hash(88'h4206D5F6D7252559B5FAD8);

        // TEST 5: Three-bit message
        $display("TEST 5: Three-bit message 101");

        begin_message();

        send_fragment(8'hA0, 4'd3, 1);

        check_hash(88'h9519AEC8A075EDA55158EC);

        // TEST 6: Official ISO vector
        $display("TEST 6: ISO reference vector");

        begin_message();

        for (i = 26; i >= 0; i = i - 1) begin

            send_fragment(
                iso_message[8*i +: 8],
                4'd8,
                (i == 0)
            );

        end

        check_hash(88'h69971BF96DEF95BFC46822);

        // Final result
        $display("======================================");
        $display("Total messages: %0d", messages);

        if ((errors == 0) && (messages == 6))
            $display("RESULTADO: TODOS LOS TESTS PASARON");
        else
            $display("RESULTADO: %0d ERRORES", errors);

        $display("======================================");

        $finish;

    end

    // Simulation timeout
    initial begin

        #(130000 * CLK_PERIOD_NS);

        $display("FAIL: Simulation timeout");

        $finish;

    end

endmodule