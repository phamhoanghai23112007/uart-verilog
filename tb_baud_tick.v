`timescale 1ns/1ps
module tb_baud_tick;
    reg clk = 0, rst = 1, en = 0;
    wire tick;
    baud_tick #(.CLKS_PER_BIT(4)) u_bt (.clk(clk), .rst(rst), .en(en), .tick(tick));
    always #5 clk = ~clk;
    integer cyc = 0;
    always @(posedge clk) begin
        cyc <= cyc + 1;
        $display("cyc=%0d en=%b cnt=%0d tick=%b", cyc, en, u_bt.cnt, tick);
    end
    initial begin
        $dumpfile("baud_tick.vcd"); $dumpvars(0, tb_baud_tick);
        @(negedge clk); rst = 0;
        @(negedge clk); en = 1;
        repeat (10) @(negedge clk);
        en = 0;
        repeat (2) @(negedge clk);
        en = 1;
        repeat (5) @(negedge clk);
        $finish;
    end
endmodule
