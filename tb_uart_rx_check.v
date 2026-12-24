`timescale 1ns/1ps
module tb_uart_rx_check;
    localparam CPB    = 8;
    localparam N_RAND = 20;

    reg        clk = 0;
    reg        rst = 1;
    reg        rx  = 1;          // dây nghỉ ở mức 1
    wire [7:0] rx_data;
    wire       rx_valid;

    uart_rx #(.CLKS_PER_BIT(CPB)) dut (
        .clk(clk), .rst(rst), .rx(rx),
        .rx_data(rx_data), .rx_valid(rx_valid)
    );

    always #5 clk = ~clk;

    reg [7:0] expected [0:63];
    integer   n_sent = 0, n_recv = 0, errors = 0;

    // ---------- Task: tự "đóng vai bên phát", đẩy 1 khung ra dây rx ----------
    // stop_ok = 0 để cố tình gửi stop bit sai
    integer j;
    task send_frame(input [7:0] b, input stop_ok);
        begin
            if (stop_ok) begin                      // ghi đáp án TRƯỚC khi gửi
                expected[n_sent] = b;
                n_sent = n_sent + 1;
            end
            rx = 1'b0;                              // start
            repeat (CPB) @(negedge clk);
            for (j = 0; j < 8; j = j + 1) begin
                rx = b[j];                          // LSB trước
                repeat (CPB) @(negedge clk);
            end
            rx = stop_ok ? 1'b1 : 1'b0;             // stop
            repeat (CPB) @(negedge clk);
            rx = 1'b1;                              // về nghỉ
        end
    endtask

    // ---------- Monitor: mỗi khi rx_valid = 1 thì so với đáp án ----------
    always @(posedge clk) begin
        if (rx_valid) begin
            if (rx_data !== expected[n_recv]) begin
                $display("[%0t] FAIL: byte %0d mong doi %h, nhan %h",
                         $time, n_recv, expected[n_recv], rx_data);
                errors = errors + 1;
            end else
                $display("[%0t] ok  : byte %0d = %h", $time, n_recv, rx_data);
            n_recv = n_recv + 1;
        end
    end

    integer k;
    initial begin
        $dumpfile("uart_rx_check.vcd");
        $dumpvars(0, tb_uart_rx_check);
        repeat (3) @(negedge clk);
        rst = 0;
        repeat (5) @(negedge clk);

        // 1. Byte góc cạnh, gửi liền nhau (không có thời gian nghỉ)
        send_frame(8'h41, 1);
        send_frame(8'h00, 1);
        send_frame(8'hFF, 1);
        send_frame(8'h55, 1);
        send_frame(8'hAA, 1);

        // 2. Nhiễu: dây tụt xuống 0 trong 2 chu kỳ (ngắn hơn nửa bit)
        repeat (3*CPB) @(negedge clk);
        rx = 0; repeat (2) @(negedge clk); rx = 1;
        repeat (3*CPB) @(negedge clk);

        // 3. Khung có stop bit sai: phải bị bỏ, không được báo rx_valid
        send_frame(8'h3C, 0);
        repeat (3*CPB) @(negedge clk);

        // 4. Byte ngẫu nhiên
        for (k = 0; k < N_RAND; k = k + 1)
            send_frame($random, 1);

        repeat (3*CPB) @(negedge clk);

        if (n_recv != n_sent) begin
            $display("FAIL: mong doi %0d byte, nhan %0d byte", n_sent, n_recv);
            errors = errors + 1;
        end
        if (errors == 0)
            $display("=== PASS: %0d/%0d byte dung (nhieu va stop sai deu bi loai) ===",
                     n_recv, n_sent);
        else
            $display("=== FAIL: %0d loi ===", errors);
        $finish;
    end

    initial begin
        #(5_000_000);
        $display("TIMEOUT");
        $finish;
    end
endmodule
