`timescale 1ns/10ps

// Top level file for Single-Cycle CPU. 
// This file essentially just connects all the wires between stages. 
//      iFetch --> decode --> execute --> mem --> wb
module cpu(clk, reset);

    input logic clk, reset;

    // inversted clock for the register file, so writes happen on the falling edge
    logic invClk;
    not #0.05 rfClkInv (invClk, clk);;

    // wires between stages:
    // -- instruction fetch wires
    logic [63:0] programCounter, pcPlus4_if;
    logic [31:0] instruction_if;

    // -- instruction decode wires
    logic [31:0] instruction_decode;
    logic [63:0] pc_decode, pcPlus4_decode, dataA_decode, dataB_decode, signExtend9_decode, zeroExtend12_decode, branchTarget_decode;
    logic [4:0] dest_decode, readRegister2_decode;
    logic branchZero, fwdA_execute, fwdB_execute, fwdA_memory, fwdB_memory, unconditionalBranch;
    logic branchTaken, branchRegister, Reg2Loc_decode, Link_decode;
    logic aluSource_decode, ImmSelect_decode, setFlags_decode, memWrite_decode, memToReg_decode, memRead_decode, regWrite_decode;
    logic [2:0] ALUop_decode;

    // -- execute wires
    logic [63:0] dataA_execute, dataB_execute, signExtend9_execute, zeroExtend12_execute, pcPlus4_execute, alu_execute, exResult_execute;
    logic [4:0] dest_execute;
    logic aluSource_execute, immSelect_execute, setFlags_execute, Link_execute, memWrite_execute, memToReg_execute, memRead_execute, regWrite_execute;
    logic [2:0] ALUop_execute;
    logic aluZero, storedNegative, storedOverflow;

    // -- memory wires
    logic [63:0] exResult_memory, dataB_memory, memData_memory, memResult_memory;
    logic [4:0] dest_memory;
    logic memWrite_memory, memToReg_memory, memRead_memory, regWrite_memory;

    // -- writeback wires
    logic [63:0] writeData_writeback;
    logic [4:0] dest_writeback;
    logic regWrite_writeback;

    // -- control wires
    logic [10:0] control_decode, control_execute;
    logic [3:0] control_memory, control_toMemory;
    assign control_decode = {aluSource_decode, ImmSelect_decode, ALUop_decode, setFlags_decode, Link_decode, memWrite_decode, 
                            memToReg_decode, memRead_decode, regWrite_decode};
    assign {aluSource_execute, immSelect_execute, ALUop_execute, setFlags_execute, Link_execute, memWrite_execute, 
                            memToReg_execute, memRead_execute, regWrite_execute} = control_execute;
    assign control_toMemory = {memWrite_execute, memToReg_execute, memRead_execute, regWrite_execute};
    assign {memWrite_memory, memToReg_memory, memRead_memory, regWrite_memory} = control_memory;

    // -- instruction fetch stage
    iFetch fetch (.programCounter(programCounter), .pcPlus4(pcPlus4_if), .instruction(instruction_if), 
                  .branchTarget(branchTarget_decode), .dataB(dataB_decode), .branchTaken(branchTaken), 
                  .branchRegister(branchRegister), .reset(reset), .clk(clk));

    // -- fetch/decode register stage
    pipelineRegister #(.WIDTH(32)) if_id_instruction (.q(instruction_decode), .d(instruction_if), .reset(reset), .clk(clk));
    pipelineRegister #(.WIDTH(64)) if_id_pc (.q(pc_decode), .d(programCounter), .reset(reset), .clk(clk));
    pipelineRegister #(.WIDTH(64)) if_id_pcPlus4 (.q(pcPlus4_decode), .d(pcPlus4_if), .reset(reset), .clk(clk));

    // -- instruction decode stage
    control ctrl (.opcode(instruction_decode[31:21]), .cond(instruction_decode[4:0]), .aluZero(branchZero), .storedNegative(storedNegative),
                  .storedOverflow(storedOverflow), .Reg2Loc(Reg2Loc_decode), .aluSource(aluSource_decode), .ImmSelect(ImmSelect_decode),
                  .aluOp(ALUop_decode), .RegWrite(regWrite_decode), .MemToReg(memToReg_decode), .Link(Link_decode), .MemWrite(memWrite_decode),
                  .MemRead(memRead_decode), .unconditionalBranch(unconditionalBranch), .branchTaken(branchTaken), .branchRegister(branchRegister),
                  .setFlags(setFlags_decode));
    
    forwardingUnit fwdUnit (.fwd_a_EX(fwdA_execute), .fwd_b_EX(fwdB_execute), .fwd_a_MEM(fwdA_memory), .fwd_b_MEM(fwdB_memory),
                            .Aa(instruction_decode[9:5]), .Ab(readRegister2_decode), .executeDest(dest_execute), .memoryDest(dest_memory),
                            .exRegWrite(regWrite_execute), .memRegWrite(regWrite_memory));
    
    decode decodeStage (.dataA(dataA_decode), .dataB(dataB_decode), .signExtend9(signExtend9_decode), .zeroExtend12(zeroExtend12_decode),
                        .branchTarget(branchTarget_decode), .dest(dest_decode), .readRegister2(readRegister2_decode),
                        .branchZero(branchZero), .instruction(instruction_decode), .pc(pc_decode), .unconditionalBranch(unconditionalBranch),
                        .writeData(writeData_writeback), .writeRegister(dest_writeback), .exResult(exResult_execute), .memResult(memResult_memory),
                        .fwdA_EX(fwdA_execute), .fwdB_EX(fwdB_execute), .fwdA_MEM(fwdA_memory), .fwdB_MEM(fwdB_memory),
                        .Reg2Loc(Reg2Loc_decode), .Link(Link_decode), .RegWrite(regWrite_writeback), .clk(invClk));

    // -- decode/execute register stage
    pipelineRegister #(.WIDTH(64)) idexDataA (.q(dataA_execute), .d(dataA_decode), .reset, .clk);
    pipelineRegister #(.WIDTH(64)) idexDataB (.q(dataB_execute), .d(dataB_decode), .reset, .clk);
    pipelineRegister #(.WIDTH(64)) idexSignExtend9 (.q(signExtend9_execute), .d(signExtend9_decode), .reset, .clk);
    pipelineRegister #(.WIDTH(64)) idexZeroExtend12 (.q(zeroExtend12_execute), .d(zeroExtend12_decode), .reset, .clk);
    pipelineRegister #(.WIDTH(64)) idexPCPlus4 (.q(pcPlus4_execute), .d(pcPlus4_decode), .reset, .clk);
    pipelineRegister #(.WIDTH(5))  idexDest (.q(dest_execute), .d(dest_decode), .reset, .clk);
    pipelineRegister #(.WIDTH(11)) idexControl (.q(control_execute), .d(control_decode), .reset, .clk);

    // -- execute stage
    execute execStage(.aluResult(alu_execute), .executeResult(exResult_execute), .aluZero, .storedNegative, .storedOverflow, .dataA(dataA_execute),
                      .dataB(dataB_execute), .signExtend9(signExtend9_execute), .zeroExtend12(zeroExtend12_execute), .pcPlus4(pcPlus4_execute),
                      .aluSource(aluSource_execute), .ImmSelect(immSelect_execute), .aluOp(ALUop_execute), .setFlags(setFlags_execute), .Link(Link_execute),
                      .reset, .clk);

    // -- execute/mem register stage
    pipelineRegister #(.WIDTH(64)) exmemResult (.q(exResult_memory), .d(exResult_execute), .reset, .clk);
    pipelineRegister #(.WIDTH(64)) exmemDataB (.q(dataB_memory), .d(dataB_execute), .reset, .clk);
    pipelineRegister #(.WIDTH(5)) exmemDest (.q(dest_memory), .d(dest_execute), .reset, .clk);
    pipelineRegister #(.WIDTH(4)) exmemControl (.q(control_memory), .d(control_toMemory), .reset, .clk);

    // -- memory stage
    mem memoryStage (.memData(memData_memory), .aluResult(exResult_memory), .dataB(dataB_memory), .MemWrite(memWrite_memory), .MemRead(memRead_memory),
                     .clk);

    wb wbStage (.writeData(memResult_memory), .aluResult(exResult_memory), .memoryData(memData_memory), .MemToReg(memToReg_memory));

    // -- memory/wb stage this lab is poop
    pipelineRegister #(.WIDTH(64)) memwbWriteData (.q(writeData_writeback), .d(memResult_memory), .reset, .clk);
    pipelineRegister #(.WIDTH(5))  memwbDest (.q(dest_writeback), .d(dest_memory), .reset, .clk);
    pipelineRegister #(.WIDTH(1)) memwbRegWrite (.q(regWrite_writeback), .d(regWrite_memory), .reset, .clk);

endmodule