`timescale 1ns / 1ps

module spongent_state_register(
    input wire clk,
    input wire rst,
    input wire load,
    input wire shift_en,

    input wire [87:0] state_in,
    input wire [3:0] nibble_in,

    output reg [87:0] state_out,
    output wire [3:0] nibble_out
    );

    // Extract least significant nibble
    assign nibble_out = state_out[3:0];

    // State register
    always @(posedge clk) begin

        if (rst)
            state_out <= 88'b0;

        else if (load)
            state_out <= state_in;

        else if (shift_en)
            state_out <= {nibble_in, state_out[87:4]};

    end

endmodule