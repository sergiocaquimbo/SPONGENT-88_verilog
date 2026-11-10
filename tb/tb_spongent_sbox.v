`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 11:26:09 AM
// Design Name: 
// Module Name: tb_spongent_sbox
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


module tb_spongent_sbox;
    
    reg [3:0] data_in;
    wire [3:0] data_out;
    
    reg [63:0] expected = 64'hEDB0214F7A859C36;
    reg [3:0] expected_value;
    
    integer i;
    integer errors = 0;
    
    spongent_sbox dut (
        .data_in(data_in),
        .data_out(data_out)
    );
    
    initial begin
    
        for (i = 0; i < 16; i = i + 1) begin
            
            data_in = i;
            
            expected_value = expected[63 - 4*i -: 4];
            #10;
            
            if (data_out !== expected_value) begin         
                $display(
                    "ERROR: Entrada=%h, Esperado=%h, Obtenido=%h",
                    data_in, expected_value, data_out
                );
                
                errors = errors +1;
                
            end
        
            else begin
        
                $display(
                
                    "OK: SBOX[%h] = %h",
                    data_in, data_out
                );
            
            end
        
        end
        
        if (errors == 0)
            $display("PASS: Todas las sustituciones son correctas");
        else
            $display("FAIL: %0d errores encontrados", errors);
            
        $finish;
        
    end
endmodule
