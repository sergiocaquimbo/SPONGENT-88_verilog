`timescale 1ns / 1ps

module spongent_round(
    input wire [87:0] state_in,
    input wire [5:0] round_constant,
    output wire [87:0] state_out
    );

    wire [87:0] state_after_addcounter;
    wire [87:0] state_after_sbox;

    // ----------------------------------
    // Stage 1: AddCounter
    // ----------------------------------

    spongent_addcounter addcounter_inst (
        .state_in(state_in),
        .round_constant(round_constant),
        .state_out(state_after_addcounter)
    );

    // ----------------------------------
    // Stage 2: SBox Layer
    // ----------------------------------

    genvar i;

    generate
        for (i = 0; i < 22; i = i + 1) begin: sbox_layer

            spongent_sbox sbox_inst (
                .data_in(state_after_addcounter[4*i +: 4]),
                .data_out(state_after_sbox[4*i +: 4])
            );

        end
    endgenerate

    // ----------------------------------
    // Stage 3: PLayer
    // ----------------------------------

    spongent_player player_inst (
        .state_in(state_after_sbox),
        .state_out(state_out)
    );

endmodule