`timescale 1ns/1ps
// Thí nghiệm: TX và RX dùng tốc độ hơi khác nhau
module tb_mismatch;
    parameter TX_CPB = 16;
    parameter RX_CPB = 16;
    localparam N = 50;

    reg        clk = 0, rst = 1, tx_start = 0;
    reg  [7:0] tx_data = 0;
    wire       serial, tx_busy, rx_valid;
    wire [7:0] rx_data;

    uart_tx #(.CLKS_PER_BIT(TX_CPB)) u_tx (.clk(clk), .rst(rst), .tx_start(tx_start),
        .tx_data(tx_data), .tx(serial), .tx_busy(tx_busy));
    uart_rx #(.CLKS_PER_BIT(RX_CPB)) u_rx (.clk(clk), .rst(rst), .rx(serial),
        .rx_data(rx_data), .rx_valid(rx_valid));

    always #5 clk = ~clk;

    reg [7:0] expected [0:127];
    integer n_sent = 0, n_recv = 0, errors = 0, k;

    always @(posedge clk)
        if (rx_valid) begin
            if (rx_data !== expected[n_recv]) errors = errors + 1;
            n_recv = n_recv + 1;
        end

    initial begin
        repeat (3) @(negedge clk); rst = 0; repeat (5) @(negedge clk);
        for (k = 0; k < N; k = k + 1) begin
            wait (!tx_busy); @(negedge clk);
            expected[n_sent] = $random; tx_data = expected[n_sent]; n_sent = n_sent + 1;
            tx_start = 1; @(negedge clk); tx_start = 0; @(negedge clk);
        end
        wait (!tx_busy); repeat (4*TX_CPB) @(negedge clk);
        errors = errors + (n_sent - n_recv);
        $display("TX_CPB=%0d RX_CPB=%0d (lech %0d%%): %0d/%0d byte dung -> %s",
                 TX_CPB, RX_CPB, (RX_CPB-TX_CPB)*100/TX_CPB,
                 n_sent - errors, n_sent, (errors==0) ? "PASS" : "FAIL");
        $finish;
    end
endmodule
