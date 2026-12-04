onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate /cpustim/numCycles
add wave -noupdate /cpustim/reset
add wave -noupdate /cpustim/clk
add wave -noupdate /cpustim/i
add wave -noupdate /cpustim/clk
add wave -noupdate /cpustim/reset
add wave -noupdate -radix unsigned /cpustim/dut/programCounter
add wave -noupdate -radix binary /cpustim/dut/execStage/flags
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 150
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ps
update
WaveRestoreZoom {6985482240 ps} {7040270336 ps}
