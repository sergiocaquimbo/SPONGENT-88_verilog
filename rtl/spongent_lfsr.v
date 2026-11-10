`timescale 1ns / 1ps

module spongent_lfsr(

    input wire clk,
    input wire rst,
    input wire en,
    output reg [5:0] out    

    );
    
    wire fb;
    
    assign fb = out[5] ^ out[4]; //x^6 + x^5 + 1
    
    always @(posedge clk) begin
    
        if(rst)
            out <= 6'b000101;
        
        else if (en)
            out <= {out[4:0], fb};
    
    end    
endmodule
