`timescale 1ns / 1ps

module tb_spongent_lfsr;

    parameter integer CLK_PERIOD_NS = 10000;

    // Testbench Signals
    reg clk;
    reg rst;
    reg en;

    wire [5:0] out;

    // Verification Variables
    reg [5:0] expected [0:44];

    integer i;
    integer errors = 0;

    // LFSR Instance
    spongent_lfsr dut (
        .clk(clk),
        .rst(rst),
        .en(en),
        .out(out)
    );

    // Clock
    initial clk = 0;
    always #(CLK_PERIOD_NS / 2) clk = ~clk;

    // Expected LFSR Values
    initial begin
        expected[0]  = 6'h0A;
        expected[1]  = 6'h14;
        expected[2]  = 6'h29;
        expected[3]  = 6'h13;
        expected[4]  = 6'h27;
        expected[5]  = 6'h0F;
        expected[6]  = 6'h1E;
        expected[7]  = 6'h3D;
        expected[8]  = 6'h3A;
        expected[9]  = 6'h34;
        expected[10] = 6'h28;
        expected[11] = 6'h11;
        expected[12] = 6'h23;
        expected[13] = 6'h07;
        expected[14] = 6'h0E;
        expected[15] = 6'h1C;
        expected[16] = 6'h39;
        expected[17] = 6'h32;
        expected[18] = 6'h24;
        expected[19] = 6'h09;
        expected[20] = 6'h12;
        expected[21] = 6'h25;
        expected[22] = 6'h0B;
        expected[23] = 6'h16;
        expected[24] = 6'h2D;
        expected[25] = 6'h1B;
        expected[26] = 6'h37;
        expected[27] = 6'h2E;
        expected[28] = 6'h1D;
        expected[29] = 6'h3B;
        expected[30] = 6'h36;
        expected[31] = 6'h2C;
        expected[32] = 6'h19;
        expected[33] = 6'h33;
        expected[34] = 6'h26;
        expected[35] = 6'h0D;
        expected[36] = 6'h1A;
        expected[37] = 6'h35;
        expected[38] = 6'h2A;
        expected[39] = 6'h15;
        expected[40] = 6'h2B;
        expected[41] = 6'h17;
        expected[42] = 6'h2F;
        expected[43] = 6'h1F;
        expected[44] = 6'h3F;
    end

    initial begin

        rst = 1;
        en  = 0;

        $display("======================================");
        $display("      SPONGENT-88 LFSR TESTBENCH");
        $display("======================================");

        // RST
        @(posedge clk);
        #1;

        if (out !== 6'b000101) begin
            $display("ERROR: Reset incorrecto");
            errors = errors + 1;
        end
        else
            $display("PASS: Reset = %b", out);

        // Desactivar reset en flanco de bajada
        @(negedge clk);
        rst = 0;

        // Verificar que no avance con en = 0
        @(posedge clk);
        #1;

        if (out !== 6'b000101) begin
            $display("ERROR: LFSR avanzo con en = 0");
            errors = errors + 1;
        end
        else
            $display("PASS: Enable = 0, estado estable");

        // Activar enable
        @(negedge clk);
        en = 1;

        // Verificar los 45 avances
        for (i = 0; i < 45; i = i + 1) begin

            @(posedge clk);
            #1;

            if (out !== expected[i]) begin
                $display(
                    "ERROR | Ciclo %02d | Esperado=%h | Obtenido=%h",
                    i+1, expected[i], out
                );

                errors = errors + 1;
            end
            else begin
                $display(
                    "PASS  | Ciclo %02d | LFSR=%b (%h)",
                    i+1, out, out
                );
            end

        end

        // Desactivar enable
        @(negedge clk);
        en = 0;

        // Verificar retención del estado
        repeat (3) begin
            @(posedge clk);
            #1;

            if (out !== 6'h3F) begin
                $display("ERROR: Estado no retenido");
                errors = errors + 1;
            end
        end

        // Reiniciar nuevamente
        @(negedge clk);
        rst = 1;

        @(posedge clk);
        #1;

        if (out !== 6'b000101) begin
            $display("ERROR: Reset final incorrecto");
            errors = errors + 1;
        end
        else
            $display("PASS: Reset final correcto");

        // Resultado final
        $display("======================================");

        if (errors == 0)
            $display("RESULTADO: TODOS LOS TESTS PASARON");
        else
            $display("RESULTADO: %0d ERRORES", errors);

        $display("======================================");

        $finish;

    end

endmodule
