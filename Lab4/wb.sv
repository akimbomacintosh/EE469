`timescale 1ns/10ps

// write back is now located in the mem stage before the mem/wb register. its output is the new mem forwarding value
// and the data that gets carried back to the register file. link mux moved to execute.
module wb (writeData, aluResult, memoryData, pcPlus4, MemToReg);
    output logic [63:0] writeData;
    // write data that goes into mem/wb forwarded from the mem stage
    input logic [63:0] aluResult, memoryData, pcPlus4;
    input logic MemToReg;
    // aluresult is the result from execute/mem (alu output of pc+4)
    // memdata is the value read from data memory
    // MemToReg picks between aluresult or memorydata

    // picks between tje alu or data memory
    mux2_1_special #(.WIDTH(64)) writeBackMux1 (.out(writeData), .i0(aluResult), .i1(memoryData), .select(MemToReg));

endmodule

module wb_testbench();
    logic [63:0] writeData, aluResult, memoryData;
    logic MemToReg;

    wb dut (.writeData, .aluResult, .memoryData, .MemToReg);

    initial begin
        // give each input a different value so writeData shows which was picked
        aluResult <= 64'd67;
        memoryData <= 64'd76;

        // ADDI, ADDS or SUBS, writeData is aluResult = 5
        MemToReg <= 0;
        #10;

        // test 2: LDUR, writeData should be memData = 1234
        MemToReg <= 1;
        #10;

        $stop;
    end
endmodule