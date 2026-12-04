`timescale 1ns/10ps

// Top level file for Single-Cycle CPU. 
// This file essentially just connects all the wires between stages. 
//      iFetch --> decode --> execute --> mem --> wb
module cpu(clk, reset);

    input logic clk, reset;

    // inversted clock for the register file, so writes happen on the falling edge
    logic invClk;
    assign invClk = ~clk;

    // wires between stages:
    // -- instruction fetch wires
    logic [63:0] programCounter, pcPlus4_if;
    logic [31:0] instruction_if;

    // -- instruction decode wires
    logic [31:0] instruction_decode;
    logic [63:0] pc_decode, pcPlus4_decode, dataA_decode, dataB_decode, signExtend9_decode, zeroExtend12_decode, branchTarget_decode;
    logic [4:0] dest_decode, readRegister2_decode;
    logic branchZero, fwdA_execute, fwdB_execute, fwdA_memory, fwdB_memory, unconditionalBranch;
    logic branchTaken, branchRegister, Reg2Loc_decode, Link_decode, RegWrite_decode;
    logic aluSource_decode, ImmSelect_decode, setFlags_decode, memWrite_decode, memToReg_decode, memRead_decode, regWrite_decode;
    logic [2:0] ALUop_decode;

    // -- execute wires
    logic [63:0] dataA_execute, dataB_execute, signExtend9_execute, zeroExtend12_execute, pcPlus4_execute, alu_execute, exResult_execute;
    logic [4:0] dest_execute;
    logic aluSource_execute, immSelect_execute, setFlags_execute, Link_execute, memWrite_execute, memToReg_execute, memRead_execute, regWrite_execute;
    logic [2:0] ALUop_execute;
    logic aluZero, storedNegative, storedOverflow;

    // -- memory wires
    logic [63:0] exResult_memory, dataB_memory, memResult_memory;
    logic [4:0] dest_memory;
    logic memWrite_memory, memToReg_memory, memRead_memory, regWrite_memory;

    // -- writeback wires
    logic [63:0] writeData_writeback;
    logic [4:0] dest_writeback;
    logic regWrite_writeback;

    // -- instruction fetch stage
    iFetch fetch (.programCounter(programCounter), .pcPlus4(pcPlus4_if), .instruction(instruction_if), 
                  .branchTarget(branchTarget_decode), .signExt.dataB(dataB_execute), .branchTaken(branchTaken), 
                  .branchRegister(branchRegister), .reset(reset), .clk(clk));

    // -- instruction decode stage
    pipelineRegister #(.WIDTH(32)) if_id_instruction (.q(instruction_decode), .d(instruction_if), .reset(reset), .clk(clk));
    pipelineRegister #(.WIDTH(64)) if_id_pc (.q(pc_decode), .d(programCounter), .reset(reset), .clk(clk));
    pipelineRegister #(.WIDTH(64)) if_id_pcPlus4 (.q(pcPlus4_decode), .d(pcPlus4_if), .reset(reset), .clk(clk));
endmodule