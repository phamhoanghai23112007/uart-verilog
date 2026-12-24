#!/bin/bash
# UART in Verilog — simulation and synthesis shortcuts
# Usage: ./run.sh tx | rx | loopback | mismatch | synth | clean
set -e
RTL="baud_tick.v uart_tx.v uart_rx.v uart_top.v"

case "$1" in
  tx)
    iverilog -o sim_tx baud_tick.v uart_tx.v tb_uart_tx_check.v && vvp sim_tx ;;
  rx)
    iverilog -o sim_rx uart_rx.v tb_uart_rx_check.v && vvp sim_rx ;;
  loopback)
    iverilog -o sim_lb $RTL tb_loopback.v && vvp sim_lb ;;
  mismatch)
    for r in 94 95 96 98 100 102 104 105 106; do
      iverilog -P tb_mismatch.TX_CPB=100 -P tb_mismatch.RX_CPB=$r -o sim_mm \
        baud_tick.v uart_tx.v uart_rx.v tb_mismatch.v && vvp sim_mm | head -1
    done ;;
  synth)
    yosys -p "read_verilog $RTL; chparam -set CLKS_PER_BIT 434 uart_top; \
              synth -top uart_top -flatten; check; stat" | tee synth.log | tail -30 ;;
  clean)
    rm -f sim_* *.vcd synth.log ;;
  *)
    echo "Usage: ./run.sh tx | rx | loopback | mismatch | synth | clean" ;;
esac
