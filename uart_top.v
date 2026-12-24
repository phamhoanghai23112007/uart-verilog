`timescale 1ns/1ps
// Ghép bên phát và bên nhận: dây tx nối thẳng vào rx (loopback)
module uart_top #(
    parameter CLKS_PER_BIT = 434
)(
    input        clk,
    input        rst,
    // phía gửi
    input        tx_start,
    input  [7:0] tx_data,
    output       tx_busy,
    // phía nhận
    output [7:0] rx_data,
    output       rx_valid,
    // sợi dây UART (đưa ra ngoài để quan sát)
    output       serial
);
    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (
        .clk     (clk),
        .rst     (rst),
        .tx_start(tx_start),
        .tx_data (tx_data),
        .tx      (serial),      // TX đẩy bit ra dây
        .tx_busy (tx_busy)
    );

    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (
        .clk     (clk),
        .rst     (rst),
        .rx      (serial),      // RX đọc bit từ cùng sợi dây
        .rx_data (rx_data),
        .rx_valid(rx_valid)
    );
endmodule
