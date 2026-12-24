`timescale 1ns/1ps
module baud_tick #(
    parameter CLKS_PER_BIT = 434
)(
    input  clk,
    input  rst,
    input  en,      // 1: đang đếm, 0: giữ bộ đếm ở 0
    output tick     // xung 1 chu kỳ, mỗi CLKS_PER_BIT chu kỳ một lần
);
    localparam W = $clog2(CLKS_PER_BIT);
    reg [W-1:0] cnt;

    always @(posedge clk) begin
        if (rst || !en)
            cnt <= 0;
        else if (cnt == CLKS_PER_BIT - 1)
            cnt <= 0;
        else
            cnt <= cnt + 1'b1;
    end

    assign tick = en && (cnt == CLKS_PER_BIT - 1);
endmodule
