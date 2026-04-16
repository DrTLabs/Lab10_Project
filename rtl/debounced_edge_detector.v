`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: debounced_edge_detector
// Description: Detects rising edge of input signal with debouncing
//              Useful for mechanical button inputs on FPGA
//////////////////////////////////////////////////////////////////////////////////

module debounced_edge_detector #(
    parameter DEBOUNCE_TIME = 1_000_000  // Default: 10ms @ 100MHz
)(
    input clk,
    input rst,
    input sig,              // Input signal (noisy button)
    output edge_out         // Clean edge pulse (1 cycle)
);

    // Calculate counter width based on debounce time
    localparam COUNTER_WIDTH = $clog2(DEBOUNCE_TIME + 1);

    // Debounce counter
    reg [COUNTER_WIDTH-1:0] counter = 0;

    // Synchronized input (prevent metastability)
    reg sig_sync1 = 0;
    reg sig_sync2 = 0;

    // Debounced and delayed signals
    reg sig_debounced = 0;
    reg sig_delayed = 0;

    // Two-stage synchronizer (metastability protection)
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sig_sync1 <= 1'b0;
            sig_sync2 <= 1'b0;
        end else begin
            sig_sync1 <= sig;
            sig_sync2 <= sig_sync1;
        end
    end

    // Debounce logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            counter <= 0;
            sig_debounced <= 1'b0;
        end else begin
            // If synchronized input doesn't match debounced output
            if (sig_sync2 != sig_debounced) begin
                counter <= counter + 1;

                // If stable for long enough, update debounced signal
                if (counter >= (DEBOUNCE_TIME - 1)) begin
                    sig_debounced <= sig_sync2;
                    counter <= 0;
                end
            end else begin
                // Reset counter if signal changed
                counter <= 0;
            end
        end
    end

    // Edge detection on debounced signal
    always @(posedge clk or posedge rst) begin
        if (rst)
            sig_delayed <= 1'b0;
        else
            sig_delayed <= sig_debounced;
    end

    // Generate edge pulse
    assign edge_out = sig_debounced & ~sig_delayed;

endmodule

