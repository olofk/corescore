`default_nettype none
// CoreScore for the Forgix board (Efinix Trion T8F49 + RP2354).
//
// The T8 has no configuration flash; the RP2354 loads it over passive SPI at
// every power-up (https://bitbucket.org/adiuvo-engineering/forgix_public).
//
// o_uart_tx rides the FPGA's CDI0 configuration pin, which is idle once DONE
// is high. The stock loader firmware does not forward it, so the RP2354 needs
// the loader built with the UART bridge patch from
// https://github.com/lcapossio/fpgacapZero/tree/b028d385a76f6b65292c898985559b73cbcf942c/examples/forgix/firmware
// configured with -DFCAPZ_BRIDGE_BAUD_HZ=57600u. After programming, the
// bridge takes CDI0 over as UART0 RX and forwards the stream to the same USB
// CDC port, so corecount.py can read it there.
//
// Without the bridge the design still runs: the LEDs show a ~1 Hz heartbeat
// and UART activity.
module corescore_forgix
(
 input wire  i_clk,
 input wire  i_pll_locked,
 output wire o_uart_tx,
 output wire o_led_tx_n,
 output wire o_led_hb_n);

   wire [7:0]  tdata;
   wire        tlast;
   wire        tvalid;
   wire        tready;

   reg	       pll_locked_r;
   reg	       rst;
   reg [23:0]  hb;

   // Active-low LEDs: one flickers with UART activity, one blinks ~1 Hz.
   assign o_led_tx_n = o_uart_tx;
   assign o_led_hb_n = ~hb[23];

   always @(posedge i_clk) begin
      pll_locked_r <= i_pll_locked;
      rst <= ~pll_locked_r;
      hb <= hb + 24'd1;
   end

   corescorecore corescorecore
     (.i_clk     (i_clk),
      .i_rst     (rst),
      .o_tdata   (tdata),
      .o_tlast   (tlast),
      .o_tvalid  (tvalid),
      .i_tready  (tready));

   emitter_uart emitter
     (.i_clk     (i_clk),
      .i_rst     (rst),
      .i_tdata   (tdata),
      .i_tvalid  (tvalid),
      .o_tready  (tready),
      .o_uart_tx (o_uart_tx));

endmodule
