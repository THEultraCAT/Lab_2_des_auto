`timescale 1ns/1ps

module tb_lab2;
    // Group list number. This is the only value to edit if the list number changes.
    localparam int LIST_NUMBER = 16;
    localparam logic [31:0] LAB_DATE = 32'h1911_2026; // BCD digits DDMMYYYY
    localparam logic [31:0] LAST_NAME = "PETU";
    localparam logic [31:0] FIRST_NAME = "ANDR";
    localparam logic [31:0] BASE_ADDR = 32'h7000_0000;
    localparam logic [31:0] EVEN_MASK = 32'hAAAA_AAAA;
    localparam logic [31:0] ODD_MASK  = 32'h5555_5555;
    localparam logic [31:0] LIST_MASK = ((LIST_NUMBER % 2) != 0) ? ODD_MASK : EVEN_MASK;

    logic pclk = 1'b0;
    logic presetn = 1'b0;
    logic req_valid = 1'b0;
    logic req_ready;
    logic req_write = 1'b0;
    logic [31:0] req_addr = '0, req_wdata = '0;
    logic rsp_valid, rsp_error;
    logic [31:0] rsp_rdata;
    int check_count = 0;
    logic test_passed = 1'b0;
    logic start_wait_test = 1'b0;
    logic wait_test_done;

    apb_lab_top dut (
        .pclk, .presetn,
        .req_valid, .req_ready, .req_write, .req_addr, .req_wdata,
        .rsp_valid, .rsp_rdata, .rsp_error
    );

    apb_master_wait_test wait_test (
        .pclk, .start(start_wait_test), .done(wait_test_done)
    );

    always #10 pclk = ~pclk;

    task automatic transfer(
        input logic        write_op,
        input logic [31:0] offset,
        input logic [31:0] write_data,
        input logic        expected_error,
        input logic [31:0] expected_read
    );
        logic [31:0] address;
        address = BASE_ADDR + offset;

        @(negedge pclk);
        if (req_ready !== 1'b1)
            $fatal(1, "Master not ready for addr=0x%08h", address);
        req_valid = 1'b1;
        req_write = write_op;
        req_addr = address;
        req_wdata = write_data;

        @(negedge pclk);
        req_valid = 1'b0;
        if ({dut.psel, dut.penable, dut.pready, dut.pslverr} !== 4'b1000 ||
            dut.paddr !== address || dut.pwrite !== write_op ||
            (write_op && dut.pwdata !== write_data))
            $fatal(1, "Incorrect APB SETUP addr=0x%08h", address);

        @(negedge pclk);
        if ({dut.psel, dut.penable, dut.pready} !== 3'b111 ||
            dut.paddr !== address || dut.pwrite !== write_op ||
            dut.pslverr !== expected_error ||
            (write_op && dut.pwdata !== write_data) ||
            (!write_op && dut.prdata !== expected_read))
            $fatal(1, "Incorrect APB ACCESS addr=0x%08h read=0x%08h expected=0x%08h",
                   address, dut.prdata, expected_read);

        @(negedge pclk);
        if (rsp_valid !== 1'b1 || rsp_error !== expected_error ||
            (!write_op && rsp_rdata !== expected_read) ||
            {dut.psel, dut.penable, dut.pready, dut.pslverr} !== 4'b0000)
            $fatal(1, "Incorrect master response addr=0x%08h", address);

        check_count++;
    endtask

    function automatic logic [31:0] register_pattern(input int index, input bit invert);
        logic [31:0] pattern;
        pattern = 32'hA5A5_5A5A ^ (32'h0101_0101 * index);
        return invert ? ~pattern : pattern;
    endfunction

    task automatic reset_and_check_registers;
        presetn = 1'b0;
        repeat (2) @(negedge pclk);
        presetn = 1'b1;
        transfer(0, 32'h0, '0, 0, EVEN_MASK);
        transfer(0, 32'h4, '0, 0, '0);
        transfer(0, 32'h8, '0, 0, '0);
        transfer(0, 32'hC, '0, 0, '0);
    endtask

    initial begin
        $timeformat(-9, 0, "", 0);
        repeat (3) @(negedge pclk);
        presetn = 1'b1;

        $display("--- Part 1: bit-0 mask and retention ---");
        transfer(0, 32'h0, '0,               0, EVEN_MASK);
        transfer(1, 32'h0, 32'h1234_5678,     0, '0);
        transfer(0, 32'h0, '0,               0, EVEN_MASK);
        transfer(1, 32'h0, 32'h0000_0001,     0, '0);
        repeat (3) @(negedge pclk);
        transfer(0, 32'h0, '0,               0, ODD_MASK);
        transfer(1, 32'h0, 32'h1234_5678,     0, '0);
        transfer(0, 32'h0, '0,               0, EVEN_MASK);

        $display("--- Part 2: group number %0d, date and ASCII initials ---", LIST_NUMBER);
        transfer(1, 32'h0, LIST_NUMBER,      0, '0);
        transfer(1, 32'h4, LAB_DATE,         0, '0);
        transfer(1, 32'h8, LAST_NAME,        0, '0);
        transfer(1, 32'hC, FIRST_NAME,       0, '0);
        transfer(0, 32'h0, '0,               0, LIST_MASK);
        transfer(0, 32'h4, '0,               0, LAB_DATE);
        transfer(0, 32'h8, '0,               0, LAST_NAME);
        transfer(0, 32'hC, '0,               0, FIRST_NAME);

        $display("--- Invalid addresses and recovery ---");
        transfer(1, 32'h2, 32'hFFFF_FFFF,     1, '0);
        transfer(0, 32'h10, '0,              1, '0);
        transfer(0, 32'h0, '0,               0, LIST_MASK);

        $display("--- Synchronous reset ---");
        reset_and_check_registers();

        if (!$test$plusargs("baseline_only")) begin
            $display("--- Register bit patterns and address decoding ---");
            for (int pass = 0; pass < 2; pass++) begin
                for (int index = 1; index <= 3; index++)
                    transfer(1, 4 * index, register_pattern(index, pass == 1), 0, '0);
                for (int index = 1; index <= 3; index++)
                    transfer(0, 4 * index, '0, 0, register_pattern(index, pass == 1));
            end
            transfer(1, 32'h100, 32'hFFFF_FFFF, 1, '0);
            transfer(0, 32'h100, '0,            1, '0);
            // Test the two extremes of the 32-bit absolute address bus.
            transfer(1, 32'hFFFF_FFFF - BASE_ADDR, '1, 1, '0);
            transfer(0, 32'h0 - BASE_ADDR,         '0, 1, '0);
            transfer(0, 32'h0, '0,              0, EVEN_MASK);

            $display("--- Reset after complementary register patterns ---");
            reset_and_check_registers();

            start_wait_test = 1'b1;
            wait (wait_test_done === 1'b1);
        end

        test_passed = 1'b1;
        $display("PASS: %0d APB transfers verified", check_count);
        $finish;
    end

    initial begin
        #10000;
        $fatal(1, "APB test timed out");
    end
endmodule
