`timescale 1ns / 1ps

module spongent_padding(
    input wire clk,
    input wire rst,

    // Input interface
    input wire [7:0] in_data,
    input wire in_valid,
    input wire in_last,
    input wire [3:0] in_valid_bits,
    output wire in_ready,

    // Output interface
    output wire [7:0] out_data,
    output wire out_valid,
    output wire out_last,
    input wire out_ready
    );

    // Internal signals
    reg pending_pad;
    reg [7:0] padded_data;

    // ----------------------------------
    // Partial block padding
    // ----------------------------------

    always @(*) begin

        case (in_valid_bits)

            4'd0:
                padded_data = 8'h80;

            4'd1:
                padded_data = {in_data[7], 1'b1, 6'b0};

            4'd2:
                padded_data = {in_data[7:6], 1'b1, 5'b0};

            4'd3:
                padded_data = {in_data[7:5], 1'b1, 4'b0};

            4'd4:
                padded_data = {in_data[7:4], 1'b1, 3'b0};

            4'd5:
                padded_data = {in_data[7:3], 1'b1, 2'b0};

            4'd6:
                padded_data = {in_data[7:2], 1'b1, 1'b0};

            4'd7:
                padded_data = {in_data[7:1], 1'b1};

            default:
                padded_data = in_data;

        endcase

    end

    // ----------------------------------
    // Input handshake
    // ----------------------------------

    assign in_ready = ~rst &
                      ~pending_pad &
                      out_ready;

    // ----------------------------------
    // Output interface
    // ----------------------------------

    assign out_valid = ~rst &
                       (pending_pad | in_valid);

    assign out_data = pending_pad ? 8'h80 :
                      (in_last && in_valid_bits < 4'd8) ?
                      padded_data : in_data;

    assign out_last = out_valid &
                      (pending_pad |
                      (in_last && in_valid_bits < 4'd8));

    // ----------------------------------
    // Additional padding block control
    // ----------------------------------

    always @(posedge clk) begin

        if (rst) begin

            pending_pad <= 1'b0;

        end

        else if (pending_pad) begin

            if (out_ready)
                pending_pad <= 1'b0;

        end

        else if (in_valid && in_ready) begin

            if (in_last && in_valid_bits == 4'd8)
                pending_pad <= 1'b1;

        end

    end

endmodule