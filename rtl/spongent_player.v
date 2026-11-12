`timescale 1ns / 1ps

module spongent_player(

    input wire [87:0] state_in,
    output wire [87:0] state_out

    );
    
    genvar j;
    
    generate
        for (j = 0; j < 88; j = j + 1) begin: p_layer
        
            if (j == 87) begin
                assign  state_out[87] = state_in[87];
            end
            else begin
                assign state_out[(22*j) % 87] = state_in[j];
            end
            
        end
    endgenerate
     
endmodule
