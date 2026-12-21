`timescale 1ns / 1ps

module spongent_top(
    input wire clk,
    input wire rst,
    input wire start,

    // Message input interface
    input wire [7:0] in_data,
    input wire in_valid,
    input wire in_last,
    input wire [3:0] in_valid_bits,
    output wire in_ready,

    // Hash output interface
    output wire [87:0] hash_out,
    output wire hash_valid,

    // Global status
    output wire busy,
    output wire done
    );

    // ----------------------------------
    // Padding signals
    // ----------------------------------

    wire [7:0] pad_data;
    wire pad_valid;
    wire pad_last;
    wire pad_ready;

    // ----------------------------------
    // Absorbing signals
    // ----------------------------------

    wire [87:0] absorbing_state_in;
    wire [87:0] absorbing_state_out;

    wire absorb_zero_state;

    // ----------------------------------
    // Permutation signals
    // ----------------------------------

    wire [87:0] permutation_state_in;
    wire [87:0] permutation_state_out;

    wire perm_start;
    wire perm_busy;
    wire perm_done;
    wire perm_use_absorb;

    // ----------------------------------
    // Squeezing signals
    // ----------------------------------

    wire squeeze_clear;
    wire squeeze_capture;
    wire squeeze_full;

    wire [3:0] squeeze_count;

    // ----------------------------------
    // Module 1: Padding
    // ----------------------------------

    spongent_padding padding_inst (
        .clk(clk),
        .rst(rst),

        .in_data(in_data),
        .in_valid(in_valid),
        .in_last(in_last),
        .in_valid_bits(in_valid_bits),
        .in_ready(in_ready),

        .out_data(pad_data),
        .out_valid(pad_valid),
        .out_last(pad_last),
        .out_ready(pad_ready)
    );

    // ----------------------------------
    // Initial state selection
    // ----------------------------------

    assign absorbing_state_in = absorb_zero_state ?
                                88'b0 :
                                permutation_state_out;

    // ----------------------------------
    // Module 2: Absorbing
    // ----------------------------------

    spongent_absorbing absorbing_inst (
        .state_in(absorbing_state_in),
        .block_in(pad_data),
        .state_out(absorbing_state_out)
    );

    // ----------------------------------
    // Permutation input selection
    // ----------------------------------

    assign permutation_state_in = perm_use_absorb ?
                                  absorbing_state_out :
                                  permutation_state_out;

    // ----------------------------------
    // Module 3: Permutation
    // ----------------------------------

    spongent_permutation permutation_inst (
        .clk(clk),
        .rst(rst),
        .start(perm_start),

        .state_in(permutation_state_in),
        .state_out(permutation_state_out),

        .busy(perm_busy),
        .done(perm_done)
    );

    // ----------------------------------
    // Module 4: Squeezing
    // ----------------------------------

    spongent_squeezing squeezing_inst (
        .clk(clk),
        .rst(rst),

        .clear(squeeze_clear),
        .capture(squeeze_capture),

        .state_in(permutation_state_out),

        .hash_out(hash_out),
        .block_count(squeeze_count),
        .full(squeeze_full)
    );

    assign hash_valid = squeeze_full & ~rst;

    // ----------------------------------
    // Module 5: Global controller
    // ----------------------------------

    spongent_controller controller_inst (
        .clk(clk),
        .rst(rst),
        .start(start),

        // Padding control
        .pad_valid(pad_valid),
        .pad_last(pad_last),
        .pad_ready(pad_ready),

        // Permutation control
        .perm_busy(perm_busy),
        .perm_done(perm_done),
        .perm_start(perm_start),
        .perm_use_absorb(perm_use_absorb),

        // Absorbing control
        .absorb_zero_state(absorb_zero_state),

        // Squeezing control
        .squeeze_count(squeeze_count),
        .squeeze_clear(squeeze_clear),
        .squeeze_capture(squeeze_capture),

        // Global status
        .busy(busy),
        .done(done)
    );

endmodule