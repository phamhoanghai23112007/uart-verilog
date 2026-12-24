`timescale 1ns/1ps
module tb_loopback;
    localparam CPB    = 8;
    localparam N_RAND = 50;

    reg        clk = 0, rst = 1;
    reg        tx_start = 0;
    reg  [7:0] tx_data  = 0;
    wire       tx_busy, rx_valid, serial;
    wire [7:0] rx_data;

    uart_top #(.CLKS_PER_BIT(CPB)) dut (
        .clk(clk), .rst(rst),
        .tx_start(tx_start), .tx_data(tx_data), .tx_busy(tx_busy),
        .rx_data(rx_data), .rx_valid(rx_valid),
        .serial(serial)
    );

    always #5 clk = ~clk;

    reg [7:0] expected [0:127];
    integer   n_sent = 0, n_recv = 0, errors = 0;

    task send_byte(input [7:0] b);
        begin
            wait (!tx_busy);
            @(negedge clk);
            expected[n_sent] = b;
            n_sent   = n_sent + 1;
            tx_data  = b;
            tx_start = 1;
            @(negedge clk);
            tx_start = 0;
            @(negedge clk);
        end
    endtask

    // Monitor: mỗi byte RX báo ra phải trùng với byte đã gửi
    always @(posedge clk) begin
        if (rx_valid) begin
            if (rx_data !== expected[n_recv]) begin
                $display("[%0t] FAIL: byte %0d gui %h, nhan %h",
                         $time, n_recv, expected[n_recv], rx_data);
                errors = errors + 1;
            end
            n_recv = n_recv + 1;
        end
    end

    integer k;
    initial begin
        $dumpfile("loopback.vcd");
        $dumpvars(0, tb_loopback);
        repeat (3) @(negedge clk);
        rst = 0;
        repeat (5) @(negedge clk);

        send_byte(8'h48); send_byte(8'h61); send_byte(8'h69);   // "Hai"
        send_byte(8'h00); send_byte(8'hFF);
        send_byte(8'h55); send_byte(8'hAA);
        for (k = 0; k < N_RAND; k = k + 1)
            send_byte($random);

        wait (!tx_busy);
        repeat (2*CPB) @(negedge clk);

        if (n_recv != n_sent) begin
            $display("FAIL: gui %0d byte, nhan %0d byte", n_sent, n_recv);
            errors = errors + 1;
        end
        if (errors == 0)
            $display("=== PASS: gui %0d byte, nhan dung ca %0d byte ===", n_sent, n_recv);
        else
            $display("=== FAIL: %0d loi ===", errors);
        $finish;
    end

    initial begin
        #(10_000_000);
        $display("TIMEOUT");
        $finish;
    end
endmodule
