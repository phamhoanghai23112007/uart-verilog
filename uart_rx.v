`timescale 1ns/1ps
module uart_rx #(
    parameter CLKS_PER_BIT = 434
)(
    input            clk,
    input            rst,
    input            rx,         // dây UART vào (bất đồng bộ)
    output reg [7:0] rx_data,    // byte nhận được
    output reg       rx_valid    // xung 1 chu kỳ khi nhận xong 1 byte hợp lệ
);
    localparam IDLE  = 2'd0,
               START = 2'd1,
               DATA  = 2'd2,
               STOP  = 2'd3;

    localparam W = $clog2(CLKS_PER_BIT);

    // ---------- 1. Đồng bộ tín hiệu rx (2-FF synchronizer) ----------
    reg rx_meta, rx_sync;
    always @(posedge clk) begin
        if (rst) begin
            rx_meta <= 1'b1;
            rx_sync <= 1'b1;
        end else begin
            rx_meta <= rx;
            rx_sync <= rx_meta;
        end
    end

    // ---------- 2. FSM + bộ đếm + thanh ghi dịch ----------
    reg [1:0]   state;
    reg [W-1:0] cnt;       // đếm chu kỳ trong một bit
    reg [2:0]   bit_idx;   // đang nhận bit dữ liệu thứ mấy
    reg [7:0]   shreg;     // gom các bit nhận được

    always @(posedge clk) begin
        if (rst) begin
            state    <= IDLE;
            cnt      <= 0;
            bit_idx  <= 0;
            shreg    <= 0;
            rx_data  <= 0;
            rx_valid <= 1'b0;
        end else begin
            rx_valid <= 1'b0;                       // mặc định: không có byte mới

            case (state)
                IDLE: begin
                    cnt <= 0;
                    if (rx_sync == 1'b0)            // dây xuống 0: có thể là start bit
                        state <= START;
                end

                START: begin
                    if (cnt == CLKS_PER_BIT/2 - 1) begin   // tới giữa start bit
                        cnt <= 0;
                        if (rx_sync == 1'b0) begin         // vẫn là 0: start thật
                            bit_idx <= 0;
                            state   <= DATA;
                        end else
                            state <= IDLE;                 // đã lên lại 1: chỉ là nhiễu
                    end else
                        cnt <= cnt + 1'b1;
                end

                DATA: begin
                    if (cnt == CLKS_PER_BIT - 1) begin     // tới giữa bit dữ liệu
                        cnt   <= 0;
                        shreg <= {rx_sync, shreg[7:1]};    // LSB đến trước: dịch phải
                        if (bit_idx == 3'd7)
                            state <= STOP;
                        else
                            bit_idx <= bit_idx + 1'b1;
                    end else
                        cnt <= cnt + 1'b1;
                end

                STOP: begin
                    if (cnt == CLKS_PER_BIT - 1) begin     // tới giữa stop bit
                        cnt <= 0;
                        if (rx_sync == 1'b1) begin         // stop đúng: byte hợp lệ
                            rx_data  <= shreg;
                            rx_valid <= 1'b1;
                        end
                        state <= IDLE;                     // sai stop: bỏ byte này
                    end else
                        cnt <= cnt + 1'b1;
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
