`timescale 1ns / 1ps

module spongent_squeezing(
    input wire clk,
    input wire rst,
    input wire clear,
    input wire capture,

    input wire [87:0] state_in,

    output reg [87:0] hash_out,
    output reg [3:0] block_count,
    output wire full
    );

    wire [7:0] extracted_byte;

    // ----------------------------------
    // Extract rate bits
    // ----------------------------------

    assign extracted_byte = state_in[7:0];

    // ----------------------------------
    // Hash completion flag
    // ----------------------------------

    assign full = (block_count == 4'd11);

    // ----------------------------------
    // Hash accumulation
    // ----------------------------------

    always @(posedge clk) begin

        if (rst) begin

            hash_out <= 88'b0;
            block_count <= 4'd0;

        end

        else if (clear) begin

            hash_out <= 88'b0;
            block_count <= 4'd0;

        end

        else if (capture && !full) begin

            hash_out <= {hash_out[79:0], extracted_byte};

            block_count <= block_count + 1'b1;

        end

    end

endmodule