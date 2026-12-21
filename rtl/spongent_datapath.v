`timescale 1ns / 1ps

module spongent_datapath(
    input wire clk,
    input wire rst,
    input wire load_state,
    input wire step,

    input wire [4:0] nibble_index,
    input wire [5:0] round_constant,
    input wire [87:0] state_in,

    output wire [87:0] state_out
    );

    // Internal signals
    wire [3:0] nibble_out;
    wire [3:0] sbox_in;
    wire [3:0] sbox_out;

    wire [5:0] round_constant_rev;
    reg [3:0] counter_mask;

    wire [87:0] shifted_state;
    wire [87:0] permuted_state;
    wire [87:0] register_input;

    wire register_load;
    wire register_shift;
    wire last_nibble;

    // ----------------------------------
    // Stage 1: Round constant reversal
    // ----------------------------------

    assign round_constant_rev = {
        round_constant[0],
        round_constant[1],
        round_constant[2],
        round_constant[3],
        round_constant[4],
        round_constant[5]
    };

    // ----------------------------------
    // Stage 2: Serial AddCounter
    // ----------------------------------

    always @(*) begin

        case (nibble_index)

            5'd0:
                counter_mask = round_constant[3:0];

            5'd1:
                counter_mask = {2'b00, round_constant[5:4]};

            5'd20:
                counter_mask = {round_constant_rev[1:0], 2'b00};

            5'd21:
                counter_mask = round_constant_rev[5:2];

            default:
                counter_mask = 4'b0000;

        endcase

    end

    assign sbox_in = nibble_out ^ counter_mask;

    // ----------------------------------
    // Stage 3: Single SBox
    // ----------------------------------

    spongent_sbox sbox_inst (
        .data_in(sbox_in),
        .data_out(sbox_out)
    );

    // ----------------------------------
    // Stage 4: Shift feedback
    // ----------------------------------

    assign shifted_state = {sbox_out, state_out[87:4]};

    // ----------------------------------
    // Stage 5: PLayer
    // ----------------------------------

    spongent_player player_inst (
        .state_in(shifted_state),
        .state_out(permuted_state)
    );

    // ----------------------------------
    // Stage 6: Register control
    // ----------------------------------

    assign last_nibble = (nibble_index == 5'd21);

    assign register_load = load_state |
                           (step & last_nibble);

    assign register_shift = step &
                            ~last_nibble &
                            ~load_state;

    assign register_input = load_state ?
                            state_in : permuted_state;

    // ----------------------------------
    // Stage 7: State Register
    // ----------------------------------

    spongent_state_register state_register_inst (
        .clk(clk),
        .rst(rst),
        .load(register_load),
        .shift_en(register_shift),
        .state_in(register_input),
        .nibble_in(sbox_out),
        .state_out(state_out),
        .nibble_out(nibble_out)
    );

endmodule