`timescale 1ns / 1ps

module spongent_addcounter(
    input wire [87:0] state_in,
    input wire [5:0] round_constant,
    output wire [87:0] state_out
    );

    wire [5:0] round_constant_rev;

    assign round_constant_rev = {
        round_constant[0],
        round_constant[1],
        round_constant[2],
        round_constant[3],
        round_constant[4],
        round_constant[5]
    };

    assign state_out = state_in ^
                       {round_constant_rev, 76'b0, round_constant};

endmodule