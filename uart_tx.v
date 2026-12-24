`timescale 1ns/1ps
module uart_tx #(
    parameter CLKS_PER_BIT = 434
)(
    input        clk,
    input        rst,
    input        tx_start,   // xung 1 chu kỳ: bắt đầu gửi tx_data
    input  [7:0] tx_data,
    output       tx,         // dây UART ra (idle = 1)
    output       tx_busy     // 1 khi đang gửi
);
    localparam IDLE  = 2'd0,
               START = 2'd1,
               DATA  = 2'd2,
               STOP  = 2'd3;

    reg [1:0] state;
    reg [7:0] shreg;     // byte đang gửi, bit thấp nhất là bit sắp ra dây
    reg [2:0] bit_idx;   // đang gửi bit thứ mấy (0..7)
    wire      tick;

    // Bộ tạo nhịp: chỉ chạy khi đang gửi
    baud_tick #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_baud (
        .clk (clk),
        .rst (rst),
        .en  (state != IDLE),
        .tick(tick)
    );

    always @(posedge clk) begin
        if (rst) begin
            state   <= IDLE;
            shreg   <= 8'd0;
            bit_idx <= 3'd0;
        end else begin
            case (state)
                IDLE: if (tx_start) begin
                          shreg <= tx_data;      // chốt byte cần gửi
                          state <= START;
                      end
                START: if (tick) begin
                          bit_idx <= 3'd0;
                          state   <= DATA;
                      end
                DATA: if (tick) begin
                          shreg <= shreg >> 1;   // đưa bit tiếp theo xuống vị trí 0
                          if (bit_idx == 3'd7)
                              state <= STOP;
                          else
                              bit_idx <= bit_idx + 3'd1;
                      end
                STOP: if (tick)
                          state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end

    // Đầu ra
    assign tx = (state == START) ? 1'b0 :
                (state == DATA)  ? shreg[0] :
                                   1'b1;          // IDLE và STOP đều là 1
    assign tx_busy = (state != IDLE);
endmodule
