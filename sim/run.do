if {[batch_mode]} {
    onerror {quit -code 1 -f}
}
onbreak {resume}
if {![file exists lab2_apb.qpf]} {
    error "Run this macro from the directory containing lab2_apb.qpf"
}
file mkdir results
if {![file exists work/_info]} {
    vlib work
}
vlog -work work -sv rtl/apb_master.sv rtl/apb_slave.sv rtl/apb_lab_top.sv \
    sim/apb_master_wait_test.sv sim/tb_lab2.sv
vsim -t 1ps -onfinish stop -voptargs=+acc -wlf results/lab2_apb.wlf work.tb_lab2

log -r sim:/tb_lab2/*
vcd file results/lab2_apb.vcd
vcd add /tb_lab2/pclk /tb_lab2/presetn /tb_lab2/rsp_valid /tb_lab2/rsp_error
vcd add /tb_lab2/dut/psel /tb_lab2/dut/penable /tb_lab2/dut/pready
vcd add /tb_lab2/dut/pwrite /tb_lab2/dut/pslverr /tb_lab2/dut/paddr
vcd add /tb_lab2/dut/pwdata /tb_lab2/dut/prdata /tb_lab2/dut/slave/register_with_some_name
vcd add /tb_lab2/wait_test/presetn /tb_lab2/wait_test/psel /tb_lab2/wait_test/penable
vcd add /tb_lab2/wait_test/pready /tb_lab2/wait_test/pwrite /tb_lab2/wait_test/pslverr
vcd add /tb_lab2/wait_test/paddr /tb_lab2/wait_test/pwdata /tb_lab2/wait_test/prdata
vcd add /tb_lab2/wait_test/rsp_valid /tb_lab2/wait_test/rsp_error /tb_lab2/wait_test/rsp_rdata
if {![batch_mode]} {
    source sim/waves.do
}

run -all
vcd flush
if {[examine -radix unsigned sim:/tb_lab2/test_passed] ne "1"} {
    error "APB test did not pass"
}
if {![batch_mode]} {
    wave zoom full
}
