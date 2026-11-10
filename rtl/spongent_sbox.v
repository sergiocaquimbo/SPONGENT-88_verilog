`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 11:03:49 AM
// Design Name: 
// Module Name: spongent_sbox
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module spongent_sbox(
    input wire [3:0] data_in,
    output reg [3:0] data_out
    );
    
    always @(*) begin
        case (data_in)
            4'h0: data_out = 4'hE;
            4'h1: data_out = 4'hD;
            4'h2: data_out = 4'hB;
            4'h3: data_out = 4'h0;
            4'h4: data_out = 4'h2;
            4'h5: data_out = 4'h1;
            4'h6: data_out = 4'h4;
            4'h7: data_out = 4'hF;
            4'h8: data_out = 4'h7;
            4'h9: data_out = 4'hA;
            4'hA: data_out = 4'h8;
            4'hB: data_out = 4'h5;
            4'hC: data_out = 4'h9;
            4'hD: data_out = 4'hC;
            4'hE: data_out = 4'h3;
            4'hF: data_out = 4'h6;
            default: data_out = 4'h0;
        endcase
    end
endmodule
