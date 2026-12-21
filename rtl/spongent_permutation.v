`timescale 1ns / 1ps

module spongent_permutation(
    input wire clk,
    input wire rst,
    input wire start,

    input wire [87:0] state_in,

    output wire [87:0] state_out,
    output reg busy,
    output reg done
    );

    // ----------------------------------
    // Internal counters
    // ----------------------------------

    reg [4:0] nibble_counter;
    reg [5:0] round_counter;

    // ----------------------------------
    // Internal signals
    // ----------------------------------

    wire [5:0] round_constant;

    wire accept_start;
    wire last_nibble;
    wire last_round;

    wire lfsr_reset;
    wire lfsr_enable;

    // ----------------------------------
    // Control logic
    // ----------------------------------

    assign accept_start = start & ~busy & ~rst;

    assign last_nibble = (nibble_counter == 5'd21);

    assign last_round = (round_counter == 6'd44);

    // ----------------------------------
    // LFSR control
    // ----------------------------------

    assign lfsr_reset = rst | accept_start;

    assign lfsr_enable = busy & last_nibble;

    // ----------------------------------
    // Round constant generator
    // ----------------------------------

    spongent_lfsr lfsr_inst (
        .clk(clk),
        .rst(lfsr_reset),
        .en(lfsr_enable),
        .out(round_constant)
    );

    // ----------------------------------
    // Serial datapath
    // ----------------------------------

    spongent_datapath datapath_inst (
        .clk(clk),
        .rst(rst),
        .load_state(accept_start),
        .step(busy),
        .nibble_index(nibble_counter),
        .round_constant(round_constant),
        .state_in(state_in),
        .state_out(state_out)
    );

    // ----------------------------------
    // Permutation controller
    // ----------------------------------

    always @(posedge clk) begin

        if (rst) begin

            nibble_counter <= 5'd0;
            round_counter <= 6'd0;

            busy <= 1'b0;
            done <= 1'b0;

        end

        else begin

            // Done is a one-cycle pulse
            done <= 1'b0;

            // Start a new permutation
            if (accept_start) begin

                nibble_counter <= 5'd0;
                round_counter <= 6'd0;

                busy <= 1'b1;

            end

            // Process active permutation
            else if (busy) begin

                // End of current round
                if (last_nibble) begin

                    nibble_counter <= 5'd0;

                    // End of permutation
                    if (last_round) begin

                        busy <= 1'b0;
                        done <= 1'b1;

                    end

                    // Advance to next round
                    else begin

                        round_counter <= round_counter + 1'b1;

                    end

                end

                // Advance to next nibble
                else begin

                    nibble_counter <= nibble_counter + 1'b1;

                end

            end

        end

    end

endmodule