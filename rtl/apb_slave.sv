`timescale 1ns/1ps

module apb_slave #(
    parameter logic [31:0] BASE_ADDR = 32'h7000_0000
) (
    input  logic        pclk,
    input  logic        presetn,
    input  logic [31:0] paddr,
    input  logic [31:0] pwdata,
    input  logic        psel,
    input  logic        penable,
    input  logic        pwrite,
    output logic        pready,
    output logic        pslverr,
    output logic [31:0] prdata
);
    localparam logic [31:0] MASK_ADDR = BASE_ADDR + 32'h0;
    localparam logic [31:0] DATE_ADDR = BASE_ADDR + 32'h4;
    localparam logic [31:0] LAST_ADDR = BASE_ADDR + 32'h8;
    localparam logic [31:0] FIRST_ADDR = BASE_ADDR + 32'hC;

    logic [31:0] register_with_some_name;
    logic [31:0] date_register, last_name_register, first_name_register;
    logic address_valid;
    enum logic [1:0] {APB_SETUP, APB_W_ENABLE, APB_R_ENABLE} apb_st;

    assign address_valid = (paddr == MASK_ADDR) || (paddr == DATE_ADDR) ||
                           (paddr == LAST_ADDR) || (paddr == FIRST_ADDR);
    assign pready = presetn && psel && penable &&
                    (((apb_st == APB_W_ENABLE) && pwrite) ||
                     ((apb_st == APB_R_ENABLE) && !pwrite));
    assign pslverr = pready && !address_valid;

    always_comb begin
        prdata = '0;
        if (pready && !pwrite && address_valid) begin
            case (paddr[3:2])
                MASK_ADDR[3:2]:  prdata = register_with_some_name;
                DATE_ADDR[3:2]:  prdata = date_register;
                LAST_ADDR[3:2]:  prdata = last_name_register;
                FIRST_ADDR[3:2]: prdata = first_name_register;
                default:         prdata = '0;
            endcase
        end
    end

    always_ff @(posedge pclk) begin
        if (!presetn) begin
            apb_st                  <= APB_SETUP;
            register_with_some_name <= 32'hAAAA_AAAA;
            date_register           <= '0;
            last_name_register      <= '0;
            first_name_register     <= '0;
        end else begin
            case (apb_st)
                APB_SETUP: if (psel && !penable) begin
                    if (pwrite)
                        apb_st <= APB_W_ENABLE;
                    else
                        apb_st <= APB_R_ENABLE;
                end
                APB_W_ENABLE, APB_R_ENABLE: if (pready) begin
                    apb_st <= APB_SETUP;
                    if (pwrite && !pslverr) begin
                        case (paddr[3:2])
                            MASK_ADDR[3:2]: register_with_some_name <=
                                pwdata[0] ? 32'h5555_5555 : 32'hAAAA_AAAA;
                            DATE_ADDR[3:2]:  date_register       <= pwdata;
                            LAST_ADDR[3:2]:  last_name_register  <= pwdata;
                            FIRST_ADDR[3:2]: first_name_register <= pwdata;
                            default: begin end
                        endcase
                    end
                end
                default: apb_st <= APB_SETUP;
            endcase
        end
    end

    // synthesis translate_off
    always @(posedge pclk) begin
        if (pready) begin
            if (pslverr)
                $display("[%0t ns] APB ERROR pwrite=%0b addr=0x%08h", $time, pwrite, paddr);
            else if (pwrite)
                $display("[%0t ns] APB WRITE addr=0x%08h data=0x%08h", $time, paddr, pwdata);
            else
                $display("[%0t ns] APB READ  addr=0x%08h data=0x%08h", $time, paddr, prdata);
        end
    end
    // synthesis translate_on
endmodule
