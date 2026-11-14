/*
 * This Source Code Form is subject to the terms of the CERN Open
 * Hardware Licence Version 2 - Strongly Reciprocal (CERN-OHL-S v2):
 * https://ohwr.org/cern_ohl_s_v2.txt (see the LICENSE file).
 * Notice: The CDBUS Exception (see the LICENSE_EXCEPTION file)
 * grants free commercial use in FPGAs and other programmable logic
 * devices; it does not extend to ASIC design or manufacturing.
 *
 * Copyright (c) 2017-2026 DUKELEC, All rights reserved.
 *
 * Author: Duke Fong <d@d-l.io>
 *
 * Simple Dual-Port SRAM
 */

module cd_sdpram
       #(
           parameter A_WIDTH = 8,
           parameter D_WIDTH = 8
       )(
           input                    clk,
           input                    cen,    // chip enable, active low

           input      [A_WIDTH-1:0] ra,     // read addr
`ifdef CD_SPRAM_ONLY
           output     [D_WIDTH-1:0] rd,     // read data
`else
           output reg [D_WIDTH-1:0] rd,
`endif

           input      [A_WIDTH-1:0] wa,     // write addr
           input      [D_WIDTH-1:0] wd,     // write data
           input                    wen     // write enable, active low
       );

`ifdef CD_SPRAM_ONLY
// on read-write conflict, read delays 1 clock

wire [D_WIDTH-1:0] rd_ori;

`ifdef CD_SPRAM_NO_HOLD
// the ram does not keep its output during a write: take the read data from rd_bk while the address
// is not changed, so that a write never disturbs rd (it may be sampled in another clock domain)

wire rd_do = !cen && wen;       // read at the next clock edge
reg  rd_d;                      // rd_ori is new
reg  ori_ok;                    // no write since the last read
reg  bk_ok;                     // rd_bk is the data of ra_bk
reg  [A_WIDTH-1:0] ra_q;        // address of the last read
reg  [A_WIDTH-1:0] ra_bk;
reg  [D_WIDTH-1:0] rd_bk;

always @(posedge clk) begin
    rd_d <= rd_do;
    if (rd_do)
        ra_q <= ra;

    if (!wen)
        ori_ok <= 0;
    else if (rd_do)
        ori_ok <= 1;

    if (rd_d) begin
        rd_bk <= rd_ori;
        ra_bk <= ra_q;
        bk_ok <= 1;
    end
    if (cen || (!wen && wa == ra_q)) // idle (known state after power-up), or the data is replaced
        bk_ok <= 0;
end

assign rd = (ori_ok && !(bk_ok && ra_bk == ra_q)) ? rd_ori : rd_bk;

`else
assign rd = rd_ori;
`endif

cd_spram #(.A_WIDTH(A_WIDTH), .D_WIDTH(D_WIDTH)) cd_spram_m(
    .clk(clk),
    .cen(cen & wen),

    .addr(wen ? ra : wa),

    .rd(rd_ori),

    .wd(wd),
    .wen(wen)
);

`else

reg [D_WIDTH-1:0] ram[2**A_WIDTH-1:0];

always @(posedge clk) begin
    if (!cen) begin
        if (!wen)
            ram[wa] <= wd;

        rd <= ram[ra];
    end
end

`endif

endmodule

