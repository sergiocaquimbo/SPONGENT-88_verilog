`timescale 1ns / 1ps

module spongent_absorbing(
    input wire [87:0] state_in,
    input wire [7:0] block_in,

    output wire [87:0] state_out
    );

    // Absorb message block into rate bits
    assign state_out = {
        state_in[87:8],
        state_in[7:0] ^ block_in
    };

endmodule