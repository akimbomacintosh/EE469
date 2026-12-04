`timescale 1ns/10ps
/*
this forwarding unit compares the registers that the instrictuion in DECODE is reading
(Aa and Ab are the read addresses for our two register read ports) with the two registers
ahead of it will write. 
*/
module forwardingUnit (fwd_a_EX, fwd_a_MEM, fwd_b_EX, fwd_b_MEM, Aa, Ab, 
                       executeDest, memoryDest, exRegWrite, memRegWrite);
    output logic fwd_a_EX, fwd_a_MEM, fwd_b_EX, fwd_b_MEM; // selects for port A and B's forwarding muxes
    input logic [4:0] Aa, Ab, executeDest, memoryDest; //read addresses and te register instrictions in EX and MEM will write
    input logic exRegWrite, memRegWrite; // logic for if the instruction in EX or MEM writes a register

    always_comb begin
        // forward = 1 (TRUE) if these conditions are true:
        //  1. the instruction ahead actually writes a register
        //  2. its destination is not X31 (5'd31)
        //  3. its destination equals the register the port is reading
        fwd_a_EX = exRegWrite & (executeDest != 5'd31) & (executeDest == Aa);
        fwd_a_MEM = memRegWrite & (memoryDest != 5'd31) & (memoryDest == Aa);
        
        fwd_b_EX = exRegWrite & (executeDest != 5 'd31) & (executeDest == Ab);
        fwd_b_MEM = memRegWrite & (memoryDest != 5'd31) & (memoryDest == Ab);
    end
endmodule

module forwardingUnit_testbench();
    logic fwd_a_EX, fwd_a_MEM, fwd_b_EX, fwd_b_MEM; // selects for port A and B's forwarding muxes
    logic [4:0] Aa, Ab, executeDest, memoryDest; //read addresses and te register instrictions in EX and MEM will write
    logic exRegWrite, memRegWrite; // logic for if the instruction in EX or MEM writes a register

    parameter delay = 100;

    forwardingUnit dut(.fwd_a_EX, .fwd_a_MEM, .fwd_b_EX, .fwd_b_MEM, .Aa, .Ab, 
                       .executeDest, .memoryDest, .exRegWrite, .memRegWrite);

    initial begin
        Aa = 1; Ab = 2; exRegWrite = 1; memRegWrite = 1; #10; 
        executeDest = 3; memoryDest = 4; #10 //no match: all 0
        executeDest = 1; memoryDest = 2; #10 //a_EX = 1, b_MEM = 1
        executeDest = 1; memoryDest = 1; #10 //a_EX = 1, a_MEM = 1 (EX wins in decode)
        exRegWrite = 0;
        Aa = 31; executeDest = 31; memoryDest = 31; exRegWrite = 1; #10 //X31: All 0
        $stop;
    end

endmodule