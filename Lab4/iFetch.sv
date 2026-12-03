`timescale 1ns/10ps

// instruction fetch state of the CPU that holds the proram counter, reads the current instruction and picks the next program counter
// LAB 4: 
module iFetch (programCounter, pcPlus4, instruction, branchTarget, dataB, branchTaken, branchRegister, reset, clk);
    output logic [63:0] programCounter, pcPlus4;
    // programcounter is the address we are currently running in the cpu
    // pcPlus4 is the address of the next instruction in the cpu

    output logic [31:0] instruction;
    input logic [63:0] branchTarget, dataB;
    // branchTarget is address of branch in decode plus its offset, computed in decode stage
    // dataB is the FORWARDED Register value from decode (used by BR)
    input logic branchTaken, branchRegister, reset, clk;
    // branchTaken is on pcmux2 and picks between the next instruction or the branch target
    // branchRegister is on pcmux3 and picks between the next instruction or the value in dataB

    logic [63:0] nextPC, pcAfterBranch;
    // pcAfterBranch holds the next instrcution in the case we do not branch, brTaken picks between branch target or pc + 4, 
    // nextPC holds the final next instruction, the 64 flip flips move this into programCounter on the next clock edge

   genvar i;
	generate
		for (i = 0; i < 64; i++) begin : eachBit // place 64 copies of the flipflop with the enable and lock and the input and outpit
			D_FF pcflipflop (.q(programCounter[i]), .d(nextPC[i]), .reset(reset), .clk(clk));
		end
	endgenerate

    instructmem instructionMemory (.instruction(instruction), .address(programCounter), .clk(clk));

    // does pc + 4 to get next instruction address
    // alu pcadder (.A(programCounter), .B(64'b100), .cntrl(3'b010), .result(pcPlus4));
    adder64 pcadder (.sum(pcPlus4), .a(programCounter), .b(64'b100));
    // pick between PC + 4 or the branch target
    mux2_1_special #(.WIDTH(64)) pcMux2 (.out(pcAfterBranch), .i0(pcPlus4), .i1(branchTarget), .select(branchTaken));
    // pick between the next instruction or the value in dataB
    mux2_1_special #(.WIDTH(64)) pcMux3 (.out(nextPC), .i0(pcAfterBranch), .i1(dataB), .select(branchRegister));
endmodule

module iFetch_testbench();
    logic [63:0] programCounter, pcPlus4, branchTarget, dataB;
    logic [31:0] instruction;
    logic branchTaken, branchRegister, reset, clk;
    parameter delay = 5000;

    initial begin // set up clock
		clk <= 0;
		forever #(delay/2) clk <= ~clk;
	end

    // LAB 4: branchTarget is now an input that decode computes, so testbench gives the target directly.
    iFetch dut (.programCounter, .pcPlus4, .instruction, .branchTarget, .dataB, .branchTaken, .branchRegister, .reset, .clk);

	initial begin
		// initialize all values to 0 and reset the CPU
		branchTarget <= 64'd0;
        dataB <= 64'd0;
		branchTaken <= 0;
		branchRegister <= 0;
		reset <= 1;
		@(posedge clk);
        reset <= 0;
        @(posedge clk);

        // test the PC incrementing 3 times by 4
        @(posedge clk);
		@(posedge clk);
		@(posedge clk);

        // taken branch, decode says the target is 24, pc should go to 24.
		branchTaken <= 1;
		branchTarget <= 64'd24;
		@(posedge clk);

        // taken branch backwards, deocde says target is 20, pc should go to 20.
        branchTarget <= 64'd20;
		@(posedge clk);

        // BR which is jumping to address in dataB, pc should go to 40
        branchTaken <= 0;
		branchRegister <= 1;
		dataB <= 64'd40;
		@(posedge clk);

        // go back to normal clock increments, pc should go to 44
        branchRegister <= 0;
        @(posedge clk);
        @(posedge clk);

        $stop;
    end
endmodule


