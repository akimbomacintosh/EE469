# Create work library
vlib work

# Compile Verilog
#     All Verilog files that are part of this design should have
#     their own "vlog" line below.
vlog "./full_adder.sv"
vlog "./d_ff.sv"
vlog "./mux2_1.sv"
vlog "./mux8_1.sv"
vlog "./mux32_1.sv"
vlog "./alubit.sv"
vlog "./detectzero.sv"
vlog "./alu.sv"
vlog "./iFetch.sv"
vlog "./mux2_1_special.sv"
vlog "./instructmem.sv"
vlog "./regfile.sv"
vlog "./decode.sv"
vlog "./decoder5_32.sv"
vlog "./regfile4.sv"
vlog "./execute.sv"
vlog "./mem.sv"
vlog "./wb.sv"
vlog "./control.sv"
# vlog "./cpu.sv"
vlog "./cpustim.sv"
vlog "./datamem.sv"
vlog "./adder64.sv"
vlog "./pipelineRegister.sv"
vlog "./forwardingUnit.sv"

# Call vsim to invoke simulator
#     Make sure the last item on the line is the name of the
#     testbench module you want to execute.
vsim -voptargs="+acc" -t 1ps -lib work execute_testbench
# Source the wave do file
#     This should be the file that sets up the signal window for
#     the module you are testing.
do execute_testbench_wave.do

# Set the window types
view wave
view structure
view signals

# Run the simulation
run -all

# End