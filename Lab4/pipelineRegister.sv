`timescale 1ns/10ps

// pipeline register file to create registers in between each of our stages
// it is parameterized as different sizes apply to different bit widths in cpu 
// related to control logic
module pipelineRegister #(parameter WIDTH = 64) (q, d, reset, clk);
    output logic [WIDTH-1:0] q;
    input logic [WIDTH-1:0] d;
    input logic reset, clk;

    genvar i;
    generate
        for (i = 0; i < WIDTH; i++) begin : eachbit
            D_FF flipflop (.q(q[i]), .d(d[i]), .reset(reset), .clk(clk));
        end 
    endgenerate
endmodule