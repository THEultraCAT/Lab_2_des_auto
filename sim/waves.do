add wave sim:/tb_lab2/pclk sim:/tb_lab2/presetn
add wave sim:/tb_lab2/dut/psel sim:/tb_lab2/dut/penable
add wave sim:/tb_lab2/dut/pready sim:/tb_lab2/dut/pwrite sim:/tb_lab2/dut/pslverr
add wave -radix hexadecimal sim:/tb_lab2/dut/paddr sim:/tb_lab2/dut/pwdata sim:/tb_lab2/dut/prdata
add wave -radix hexadecimal sim:/tb_lab2/dut/slave/register_with_some_name
add wave -divider {Isolated master}
add wave sim:/tb_lab2/wait_test/presetn sim:/tb_lab2/wait_test/psel sim:/tb_lab2/wait_test/penable
add wave sim:/tb_lab2/wait_test/pready sim:/tb_lab2/wait_test/pwrite sim:/tb_lab2/wait_test/pslverr
add wave -radix hexadecimal sim:/tb_lab2/wait_test/paddr sim:/tb_lab2/wait_test/pwdata sim:/tb_lab2/wait_test/prdata
add wave sim:/tb_lab2/wait_test/rsp_valid sim:/tb_lab2/wait_test/rsp_error
