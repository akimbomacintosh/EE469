`timescale 1ns/10ps

// LAB 4: Decode is the ID stage. Decode reads the instructions stored in the IF/ID register. The register file's WRITE side
// belongs to the instruction in WB, so writeData, writeRegister, and RegWrite, now come from MEM/WB.
// clk is now INVERTED, so writes land on the falling edge. 
// branchTarget hardware (UnCondBr mux, shift, branchAdder) are moved here from iFetch because its inputs all come from the instruction
// in IF/ID register: Offsets, unconditionalBronch from contrl, and pc (PC_ID).
module decode (dataA, dataB, signExtend9, zeroExtend12, branchTarget, dest, readRegister2, branchZero,instruction, pc,
               unconditionalBranch, writeData, writeRegister, exResult, memResult, fwdA_EX, fwdA_MEM, fwdB_EX, fwdB_MEM,
               Reg2Loc, Link, RegWrite, clk);
    output logic [63:0] dataA, dataB, signExtend9, zeroExtend12, branchTarget;
    output logic [4:0] dest, readRegister2;
    output logic branchZero;
    // dataA and dataB are now FORWARDED values (after the forwarding muxes)
    // dest: Link mux output (Rd, or 30 for BL0); it goes to ID/EX --> EX?MEM --> MEM/WB and comes back as writeRegister
    //readRegister2 (Ab) goes to forwarding unit.
    // branchZero: 1 when the forwarded dataB is zero, for CBZ (replaces the ALU's zero flag)
    // branchTarget: pc + offset, the address that fetch jumps to when branchTaken is 1

    // data A: Value in register Rn (the first register)
    // data B: Value in register Rm or Rd which goes to the alu, data mem, and fetch
    // sign extend9 is the LDUR and STUR address offset and zeroextend12 is the offset for ADDI which both go to execute

    input logic [31:0] instruction;
    input logic [63:0] pc, writeData, exResult, memResult;
    input logic [4:0] writeRegister;
    input logic fwdA_EX, fwdA_MEM, fwdB_EX, fwdB_MEM;
    input logic unconditionalBranch, Reg2Loc, Link, RegWrite, clk;
    //pc: PC_ID, address of current instruction in decode (from IF/ID register)
    // unconditionalBranch: Picks between 19 bit offsets for B.LT or CBZ, or 26 bit offset for B or BL.
    // writeData, writeRegister and RegWrite come from the MEM/WB register (the instruction in WB)
    // exResult (EX stage) and memResult (MEM stage): The outputs of the ex and mem stage. Sent to both forwarding muxes.
    // fwdA_EX, etc.: The forwarding mux select bits from the forwarding unit.
    // instruction: 32 bit instruction from IF/ID Register 
    // write data is the data coming back from a writeback to be written to a register
    // Reg2Loc picks between Rd and Rm
    // Link picks between Rd and x30 for BL
    // RegWrite is the write enable signal for the register file

    logic [63:0] rfA, rfB, aAfterMem, bAfterMem;
    // rfA and rfB: Raw RegFile outputs before forwarding.
    logic [63:0] signExtend19, signExtend26, branchOffset, branchOffsetShift;
    // signExtend 19 and 26 are now local variables because they're only used inside decode.
    // branchOffset holds how far we would ned to jump for a branch instruction
    // branchOffsetShift holds the branchOffset shifted left by 2 to get the byte offset.
    // read register 2 is the second register in the instruction Rm or Rd depending on Reg2Loc, this logic is the registers number

    // sign extends ensure that the top bit is filled with the same sign bit so negatives stay negative and positive stay positive
    //                      45 copies of bit 23   23 down to 5 (19 bits)                19+45= 64 bits
    assign signExtend19 = {{45{instruction[23]}}, instruction[23:5]}; // sign extend the 19 bit offset for B.LT and CBZ
    assign signExtend26 = {{38{instruction[25]}}, instruction[25:0]}; // sign extend the 26 bit offset for B and BL
    assign signExtend9 = {{55{instruction[20]}}, instruction[20:12]}; // sign extend the 9 bit offset for LDUR and STUR
    assign zeroExtend12 = {52'b0, instruction[21:10]}; // zero extend the 12 bit offset for ADDI, fill supper bits with zeros since immediates are always positive for ADDI

     // pick between Rd and Rm for the second register
    mux2_1_special #(.WIDTH(5)) regMux1 (.out(readRegister2), .i0(instruction[4:0]), .i1(instruction[20:16]), .select(Reg2Loc));
    // pick between Rd and x30 for BL: LAB 4: output is now 'dest', which travels through the pipeline.
    mux2_1_special #(.WIDTH(5)) regMux2 (.out(dest), .i0(instruction[4:0]), .i1(5'd30), .select(Link));
    // read and write to the register file
    regfile registers (.ReadData1(rfA), .ReadData2(rfB), .WriteData(writeData), .ReadRegister1(instruction[9:5]),
                       .ReadRegister2(readRegister2), .WriteRegister(writeRegister), .RegWrite(RegWrite), .clk(clk)); 

    // FORWARDING MUXES: MEM first, EX last (because EX holds priority). 
    mux2_1_special #(.WIDTH(64)) fwdMuxA1 (.out(aAfterMem), .i0(rfA), .i1(memResult), .select(fwdA_MEM));
    mux2_1_special #(.WIDTH(64)) fwdMuxA2 (.out(dataA), .i0(aAfterMem), .i1(exResult), .select(fwdA_EX));
    mux2_1_special #(.WIDTH(64)) fwdMuxB1 (.out(bAfterMem), .i0(rfB), .i1(memResult), .select(fwdB_MEM));
    mux2_1_special #(.WIDTH(64)) fwdMuxB2 (.out(dataB), .i0(bafterMem), .i1(exResult), .select(fwdB_EX));

    // zero test for CBZ on the forwarded dataB value (Lab 2 code)
    detectzero zeroCheck (.zero(branchZero), .in(dataB));

    // BRANCH TARGET (moved from iFetch)
    // does 19 bit offset for B.LT / CBZ, or 26 bit offset for B or BL
    mux2_1_special #(.WIDTH(64)) pcMux1 (.out(branchOffset), .i0(signExtend19), .i1(signExtend26), .select(unconditionalBranch));
    assign branchOffsetShift = {branchOffset[61:0], 2'b00};
    // new target is pc + offset, pc = PC_ID
    adder64 branchAdder (.sum(branchTarget), .a(pc), .b(branchOffsetShift));
endmodule

module decode_testbench();
    logic [63:0] dataA, dataB, signExtend9, zeroExtend12, branchTarget, writeData;
    logic [63:0] pc, exResult, memResult;
    logic [31:0] instruction;
    logic [4:0] dest, readRegister2, writeRegister;
    logic branchZero, fwdA_EX, fwdA_MEM, fwdB_EX, fwdB_MEM;
    logic unconditionalBranch, Reg2Loc, Link, RegWrite, clk;
    parameter delay = 5000;

    initial begin // set up clock
        clk <= 0;
        forever #(delay/2) clk <= ~clk;
    end

    decode dut (.dataA, .dataB, .signExtend9, .zeroExtend12, .branchTarget, .dest, .readRegister2, .branchZero, .instruction,
                .pc, .unconditionalBranch, .writeData, .writeRegister, .exResult, .memResult, .fwdA_EX, .fwdA_MEM, .fwdB_EX,
                .fwdB_MEM, .Reg2Loc, .Link, .RegWrite, .clk);

    initial begin
        // no forwarding unless a test turns it on
        exResult <= 64'd77; memResult <= 64'd88;
        fwdA_EX <= 0; fwdA_MEM <= 0; fwdB_EX <= 0; fwdB_MEM <= 0;
        // set instruction to address 40
        pc <= 64'd40; unconditionalBranch <= 0;

        // write 5 into X1
        //                opcode(ADDI)   Imm12       Rn    Rd
        instruction <= 32'b1001000100_000000000101_11111_00001;
        writeData <= 64'd5;
        writeRegister <= 5'd1;
        Reg2Loc <= 0;
        Link <= 0;
        RegWrite <= 1;
        @(posedge clk);

        // BL: Link = 1 makes dest = 30. Write 100 into X30 through write port.
        //                 opcode         brAddr26
        instruction <= 32'b100101_00000000000000000000000000;
        writeData <= 64'd100;
        writeRegister <= 5'd30;
        Link <= 1;
        @(posedge clk);

        // ADDS X2, X1, X30, dataA should be 5 and dataB should be 100
        //                opcode(ADDS)  Rm    shamt  Rn    Rd 
        instruction <= 32'b10101011000_11110_000000_00001_00010;
        RegWrite <= 0;
        Link <= 0;
        Reg2Loc <= 1;
        @(posedge clk);

        // STUR X1, [X1, #-7], dataA should be zero, B should be 5, and signExtend9 should be -7
        //                opcode          DAddr9      Rn    Rd
        instruction <= 32'b11111000000_111111000_00_11111_00001;
        Reg2Loc <= 0;
        @(posedge clk);

        // EXTENDERS
        // ADDI X3, X1, 2005, zeroextend should be 2005 and stay positive
        //                opcode(ADDI)   Imm12       Rn    Rd
        instruction <= 32'b1001000100_000110100111_00001_00011;
        Reg2Loc <= 0;
        @(posedge clk);

        // B.lT to go back three instrictions, signextend19 should be -3 and branchTarget = 40 - 12 = 28
        //                 opcode         condAddr19    cond
        instruction <= 32'b01010100_1111111111111111101_01011;
        @(posedge clk);

        // B back 2 instructions, signExtend should be -2 and branchTarget = 40 - 8 = 32
        //                 opcode         brAddr26
        instruction <= 32'b000101_11111111111111111111111110;
        unconditionalBranch <= 1;
        @(posedge clk);

        // FORWARDING: ADDS X2, X1, X30 again, but forward EX on port A and MEM on port B. 
        // dataA should be 77 (exResult) and dataB should be 88 (memResult)
        instruction <= 32'b10101011000_11110_000000_00001_00010;
        Reg2Loc <= 1;
        fwdA_EX <= 1; fwdB_MEM <= 1;
        @(posedge clk);
        
        // both selects on for port A, EX should win, making dataA value = 77
        fwdA_MEM <= 1;
        @(posedge clk);

        $stop;
    end
endmodule