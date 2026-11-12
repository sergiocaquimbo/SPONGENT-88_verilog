`timescale 1ns / 1ps

module tb_spongent_player;

    // Señales de entrada y salida
    reg  [87:0] state_in;
    wire [87:0] state_out;

    // Variables de verificación
    reg [87:0] expected;

    integer i;
    integer position;
    integer errors = 0;

    // Instancia del módulo P-layer
    spongent_player dut (
        .state_in(state_in),
        .state_out(state_out)
    );

    initial begin

        $display("======================================");
        $display("   SPONGENT-88 P-LAYER TESTBENCH");
        $display("======================================");

        // ----------------------------------
        // TEST 1: Vector de referencia Python
        // ----------------------------------

        state_in = 88'h0123456789ABCDEF012345;
        expected = 88'h00FF003C3C333333155555;

        #10;

        if (state_out !== expected) begin
            $display("FAIL: Vector de referencia");
            $display("Esperado: %h", expected);
            $display("Obtenido: %h", state_out);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Vector de referencia");
        end

        // ----------------------------------
        // TEST 2: Estado en cero
        // ----------------------------------

        state_in = 88'b0;
        expected = 88'b0;

        #10;

        if (state_out !== expected) begin
            $display("FAIL: Estado en cero");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Estado en cero");
        end

        // ----------------------------------
        // TEST 3: Estado en unos
        // ----------------------------------

        state_in = {88{1'b1}};
        expected = {88{1'b1}};

        #10;

        if (state_out !== expected) begin
            $display("FAIL: Estado en unos");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Estado en unos");
        end

        // ----------------------------------
        // TEST 4: Permutacion de los 88 bits
        // ----------------------------------

        for (i = 0; i < 88; i = i + 1) begin

            state_in = 88'b0;
            expected = 88'b0;

            // Activar un unico bit
            state_in[i] = 1'b1;

            // Calcular posicion de salida
            if (i == 87)
                position = 87;
            else
                position = (22*i) % 87;

            expected[position] = 1'b1;

            #10;

            // Comparar resultado
            if (state_out !== expected) begin

                $display(
                    "FAIL: Bit %0d -> Posicion %0d",
                    i, position
                );

                errors = errors + 1;

            end
            else begin

                $display(
                    "PASS: Bit %0d -> Posicion %0d",
                    i, position
                );

            end

        end

        // ----------------------------------
        // RESULTADO FINAL
        // ----------------------------------

        $display("======================================");

        if (errors == 0)
            $display("RESULTADO: TODOS LOS TESTS PASARON");
        else
            $display("RESULTADO: %0d ERRORES", errors);

        $display("======================================");

        $finish;

    end

endmodule
