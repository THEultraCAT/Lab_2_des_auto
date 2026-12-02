`timescale 1ns/1ps

module apb_master (
    input  logic        pclk,
    input  logic        presetn,
    input  logic        req_valid,
    output logic        req_ready,
    input  logic        req_write,
    input  logic [31:0] req_addr,
    input  logic [31:0] req_wdata,
    output logic        rsp_valid,
    output logic [31:0] rsp_rdata,
    output logic        rsp_error,

    output logic [31:0] paddr,
    output logic [31:0] pwdata,
    output logic        psel,
    output logic        penable,
    output logic        pwrite,
    input  logic [31:0] prdata,
    input  logic        pready,
    input  logic        pslverr
);
    typedef enum logic [1:0] {IDLE, SETUP, ACCESS} state_t;
    state_t state;

    assign req_ready = presetn && (state == IDLE);
    assign psel = (state != IDLE);
    assign penable = (state == ACCESS);

    always_ff @(posedge pclk) begin
        if (!presetn) begin
            state     <= IDLE;
            paddr     <= '0;
            pwdata    <= '0;
            pwrite    <= 1'b0;
            rsp_valid <= 1'b0;
            rsp_rdata <= '0;
            rsp_error <= 1'b0;
        end else begin
            rsp_valid <= 1'b0;
            case (state)
                IDLE: if (req_valid) begin
                    paddr  <= req_addr;
                    pwdata <= req_wdata;
                    pwrite <= req_write;
                    state  <= SETUP;
                end
                SETUP: state <= ACCESS;
                ACCESS: if (pready) begin
                    rsp_rdata <= prdata;
                    rsp_error <= pslverr;
                    rsp_valid <= 1'b1;
                    state     <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
