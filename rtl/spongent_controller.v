`timescale 1ns / 1ps

module spongent_controller(
    input wire clk,
    input wire rst,
    input wire start,

    // Padding interface
    input wire pad_valid,
    input wire pad_last,
    output reg pad_ready,

    // Permutation interface
    input wire perm_busy,
    input wire perm_done,
    output reg perm_start,
    output reg perm_use_absorb,

    // Absorbing control
    output reg absorb_zero_state,

    // Squeezing interface
    input wire [3:0] squeeze_count,
    output reg squeeze_clear,
    output reg squeeze_capture,

    // Global status
    output wire busy,
    output reg done
    );

    // ----------------------------------
    // FSM state definitions
    // ----------------------------------

    localparam [2:0]
        IDLE         = 3'd0,
        WAIT_BLOCK   = 3'd1,
        WAIT_ABSORB  = 3'd2,
        CAPTURE      = 3'd3,
        WAIT_SQUEEZE = 3'd4;

    reg [2:0] state;

    reg first_block;
    reg last_block;

    // ----------------------------------
    // Global busy flag
    // ----------------------------------

    assign busy = (state != IDLE) & ~rst;

    // ----------------------------------
    // Combinational output logic
    // ----------------------------------

    always @(*) begin

        // Default values
        pad_ready = 1'b0;

        perm_start = 1'b0;
        perm_use_absorb = 1'b0;

        absorb_zero_state = 1'b0;

        squeeze_clear = 1'b0;
        squeeze_capture = 1'b0;

        if (!rst) begin

            case (state)

                IDLE: begin

                    if (start)
                        squeeze_clear = 1'b1;

                end

                WAIT_BLOCK: begin

                    pad_ready = ~perm_busy;

                    perm_use_absorb = 1'b1;
                    absorb_zero_state = first_block;

                    if (pad_valid && pad_ready)
                        perm_start = 1'b1;

                end

                WAIT_ABSORB: begin

                    // Wait for permutation completion

                end

                CAPTURE: begin

                    if (!perm_busy && squeeze_count < 4'd11) begin

                        squeeze_capture = 1'b1;

                        // Another permutation is needed
                        // unless the last byte is being captured
                        if (squeeze_count < 4'd10)
                            perm_start = 1'b1;

                    end

                end

                WAIT_SQUEEZE: begin

                    // Wait for permutation completion

                end

                default: begin

                    // Keep default values

                end

            endcase

        end

    end

    // ----------------------------------
    // Sequential state machine
    // ----------------------------------

    always @(posedge clk) begin

        if (rst) begin

            state <= IDLE;

            first_block <= 1'b1;
            last_block <= 1'b0;

            done <= 1'b0;

        end

        else begin

            // Done is a one-cycle pulse
            done <= 1'b0;

            case (state)

                IDLE: begin

                    if (start) begin

                        first_block <= 1'b1;
                        last_block <= 1'b0;

                        state <= WAIT_BLOCK;

                    end

                end

                WAIT_BLOCK: begin

                    if (pad_valid && pad_ready) begin

                        last_block <= pad_last;
                        first_block <= 1'b0;

                        state <= WAIT_ABSORB;

                    end

                end

                WAIT_ABSORB: begin

                    if (perm_done) begin

                        if (last_block)
                            state <= CAPTURE;

                        else
                            state <= WAIT_BLOCK;

                    end

                end

                CAPTURE: begin

                    if (squeeze_capture) begin

                        // Capture of the eleventh byte
                        if (squeeze_count == 4'd10) begin

                            done <= 1'b1;
                            state <= IDLE;

                        end

                        // Wait for next squeeze permutation
                        else begin

                            state <= WAIT_SQUEEZE;

                        end

                    end

                end

                WAIT_SQUEEZE: begin

                    if (perm_done)
                        state <= CAPTURE;

                end

                default: begin

                    state <= IDLE;

                    first_block <= 1'b1;
                    last_block <= 1'b0;

                end

            endcase

        end

    end

endmodule