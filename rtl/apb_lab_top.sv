`timescale 1ns/1ps

module apb_lab_top #(
    parameter logic [31:0] BASE_ADDR = 32'h7000_0000
) (
    input  logic        pclk,
    input  logic        presetn,
    input  logic        req_valid,
    output logic        req_ready,
    input  logic        req_write,
    input  logic [31:0] req_addr,
    input  logic [31:0] req_wdata,
    output logic        rsp_valid,
    output logic [31:0] rsp_rdata,
    output logic        rsp_error
);
    logic [31:0] paddr, pwdata, prdata;
    logic psel, penable, pwrite, pready, pslverr;

    apb_master master (
        .pclk, .presetn,
        .req_valid, .req_ready, .req_write, .req_addr, .req_wdata,
        .rsp_valid, .rsp_rdata, .rsp_error,
        .paddr, .pwdata, .psel, .penable, .pwrite, .prdata, .pready, .pslverr
    );

    apb_slave #(.BASE_ADDR(BASE_ADDR)) slave (
        .pclk, .presetn,
        .paddr, .pwdata, .psel, .penable, .pwrite, .pready, .pslverr, .prdata
    );
endmodule
