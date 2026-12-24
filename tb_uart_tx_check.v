`timescale 1ns/1ps
module tb_uart_tx_check;
    // ---------------- 1. Tham số ----------------
    localparam CPB     = 8;      // CLKS_PER_BIT dùng cho mô phỏng
    localparam N_RAND  = 20;     // số byte ngẫu nhiên

    // ---------------- 2. Tín hiệu ----------------
    reg        clk = 0;
    reg        rst = 1;
    reg        tx_start = 0;
    reg  [7:0] tx_data  = 0;
    wire       tx;
    wire       tx_busy;

    // ---------------- 3. DUT ----------------
    uart_tx #(.CLKS_PER_BIT(CPB)) dut (
        .clk(clk), .rst(rst),
        .tx_start(tx_start), .tx_data(tx_data),
        .tx(tx), .tx_busy(tx_busy)
    );

    // ---------------- 4. Clock ----------------
    always #5 clk = ~clk;

    // ---------------- 5. Danh sách byte mong đợi ----------------
    reg [7:0] expected [0:63];
    integer   n_sent = 0;      // số byte đã gửi
    integer   n_recv = 0;      // số byte monitor đã đọc được
    integer   errors = 0;

    // ---------------- 6. Task gửi 1 byte ----------------
    task send_byte(input [7:0] b);
        begin
            wait (!tx_busy);                 // chờ TX rảnh
            @(negedge clk);
            tx_data  = b;
            tx_start = 1;
            expected[n_sent] = b;            // ghi lại đáp án
            n_sent   = n_sent + 1;
            @(negedge clk);
            tx_start = 0;
            @(negedge clk);                  // để tx_busy kịp lên 1
        end
    endtask

    // ---------------- 7. Monitor: đọc dây tx như một bên nhận ----------------
    integer   i;
    reg [7:0] got;
    initial begin
        forever begin
            @(negedge tx);                   // cạnh xuống = start bit
            repeat (CPB/2) @(posedge clk);   // tới giữa start bit
            if (tx !== 1'b0) begin
                $display("[%0t] LOI: start bit khong phai 0", $time);
                errors = errors + 1;
            end
            for (i = 0; i < 8; i = i + 1) begin
                repeat (CPB) @(posedge clk); // tới giữa bit dữ liệu tiếp theo
                got[i] = tx;                 // LSB trước
            end
            repeat (CPB) @(posedge clk);     // tới giữa stop bit
            if (tx !== 1'b1) begin
                $display("[%0t] LOI: stop bit khong phai 1", $time);
                errors = errors + 1;
            end
            if (got !== expected[n_recv]) begin
                $display("[%0t] FAIL: byte %0d gui %h, doc duoc %h",
                         $time, n_recv, expected[n_recv], got);
                errors = errors + 1;
            end else
                $display("[%0t] ok  : byte %0d = %h", $time, n_recv, got);
            n_recv = n_recv + 1;
        end
    end

    // ---------------- 8. Kịch bản test ----------------
    integer k;
    initial begin
        $dumpfile("uart_tx_check.vcd");
        $dumpvars(0, tb_uart_tx_check);

        repeat (3) @(negedge clk);
        rst = 0;

        // Các byte "góc cạnh"
        send_byte(8'h41);   // 'A'
        send_byte(8'h00);   // toàn 0
        send_byte(8'hFF);   // toàn 1
        send_byte(8'h55);   // 0101_0101
        send_byte(8'hAA);   // 1010_1010

        // Byte ngẫu nhiên
        for (k = 0; k < N_RAND; k = k + 1)
            send_byte($random);

        wait (!tx_busy);
        repeat (2*CPB) @(negedge clk);       // cho monitor đọc xong byte cuối

        // ---------------- 9. Tổng kết ----------------
        if (n_recv != n_sent) begin
            $display("FAIL: gui %0d byte nhung chi doc duoc %0d", n_sent, n_recv);
            errors = errors + 1;
        end
        if (errors == 0)
            $display("=== PASS: %0d/%0d byte dung ===", n_recv, n_sent);
        else
            $display("=== FAIL: %0d loi ===", errors);
        $finish;
    end

    // ---------------- 10. Chống treo ----------------
    initial begin
        #(2_000_000);
        $display("TIMEOUT: mo phong chay qua lau");
        $finish;
    end
endmodule
