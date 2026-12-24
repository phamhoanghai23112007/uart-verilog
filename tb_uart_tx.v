`timescale 1ns/1ps
module tb_uart_tx;
    localparam CPB = 4;
    reg clk = 0, rst = 1, tx_start = 0;
    reg [7:0] tx_data = 0;
    wire tx, tx_busy;

    uart_tx #(.CLKS_PER_BIT(CPB)) u_tx (
        .clk(clk), .rst(rst), .tx_start(tx_start), .tx_data(tx_data),
        .tx(tx), .tx_busy(tx_busy)
    );

    always #5 clk = ~clk;

    integer i;
    initial begin
        $dumpfile("uart_tx.vcd"); $dumpvars(0, tb_uart_tx);
        repeat (2) @(negedge clk);
        rst = 0;
        @(negedge clk);

        // Gửi 0x41 ('A')
        tx_data = 8'h41; tx_start = 1;
        @(negedge clk); tx_start = 0;

        // Đọc dây ở giữa mỗi bit: 10 bit (start, 8 data, stop)
        repeat (CPB/2) @(negedge clk);
        for (i = 0; i < 10; i = i + 1) begin
            $display("bit %0d : tx = %b", i, tx);
            repeat (CPB) @(negedge clk);
        end
        wait (!tx_busy);
        $display("tx_busy = 0, gui xong");
        $finish;
    end
endmodule
