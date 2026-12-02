if {[batch_mode]} {
    onerror {quit -code 1 -f}
}
onbreak {resume}
if {![file exists lab2_apb.qpf]} {
    error "Run this macro from the directory containing lab2_apb.qpf"
}
if {![file exists starter_work/_info]} {
    vlib starter_work
}
vlog -sv -timescale 1ns/1ps -work starter_work sim/starter/original_slave.sv sim/starter/original_tb.sv
vsim -t 1ps starter_work.TB
run 1200 ns
