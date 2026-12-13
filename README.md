# TL-Verilog Makerchip Examples

Various examples of TL-Verilog code to run in Makerchip.com. (All have custom simulation visualization.)

📸 **[Browse the visual gallery &raquo;](https://stevehoover.github.io/makerchip_examples/gallery/)** &mdash; Animated VIZ captures of many of these examples that you can view and explore in Makerchip.

<!--- To open one of these in makerchip, copy the following into your browser, and append the corresponding file name.
`https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/warp-v/master/` --->

Here are some quick-links:
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/all_examples.tlv" target="_blank" atom_fix="_">all_examples.tlv</a>: Combines many of these examples into one.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/logic_gates.tlv" target="_blank" atom_fix="_">logic_gates.tlv</a>: Simple visualization of the function of various logic gates.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/life_viz.tlv" target="_blank" atom_fix="_">life_viz.tlv</a>: Conway's Game of Life.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/sort_viz.tlv" target="_blank" atom_fix="_">sort_viz.tlv</a>: A basic circuit that sorts a set of numbers (and demonstrates Visual Debug).
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/DAC_ring_example.tlv" target="_blank" atom_fix="_">DAC_ring_example.tlv</a>: A 10-line ring network-on-chip used as an example at the Design Automation Conference in 2020.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/frog_maze.tlv" target="_blank" atom_fix="_">frog_maze.tlv</a>: A fun little maze solver.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/mandelbrot_as_img.tlv" target="_blank" atom_fix="_">mandelbrot_as_img.tlv</a>: A Mandelbrot fractal generator.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/serv.tlv" target="_blank" atom_fix="_">serv.tlv</a>: The SERV core, demonstrating how to import Verilog code.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/smith_waterman.tlv" target="_blank" atom_fix="_">smith_waterman.tlv</a>: A hardware implementation of the Smith-Waterman for genome alignment.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/tiny_tapeout_examples/tt_um_AES.tlv" target="_blank" atom_fix="_">tiny_tapeout_examples/tt_um_AES.tlv</a>: AES encryption, implemented by students in an open final project for a two-week course.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/mat_mul.tlv" target="_blank" atom_fix="_">mat_mul.tlv</a>: Output-stationary matrix multiply for ML acceleration.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/viz_demo.tlv" target="_blank" atom_fix="_">viz_demo.tlv</a>: A progressive series of simple visualizations to demonstrate Visual Debug.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/claude_booth_multiplier.tlv" target="_blank" atom_fix="_">claude_booth_multiplier.tlv</a>: A Booth multiplier explainer.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/logic_analyzer.tlv" target="_blank" atom_fix="_">logic_analyzer.tlv</a>: An example for comparison with Spade HDL.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/live_doc/CS150_Katz_Fall2000_LiveSlides.tlv" target="_blank" atom_fix="_">live_doc/CS150_Katz_Fall2000_LiveSlides.tlv</a>: Live Doc: a whole lecture slide deck (Katz, UC Berkeley CS 150), extracted at runtime from the published PDF, with its FSM slides animated by live simulation.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/pong.tlv" target="_blank" atom_fix="_">pong.tlv</a>: A self-playing game of Pong.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/tetris.tlv" target="_blank" atom_fix="_">tetris.tlv</a>: Tetris, played by a random "player".
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/fft8_viz.tlv" target="_blank" atom_fix="_">fft8_viz.tlv</a>: An 8-point FFT, with the spectral peak hopping across the output bins as the input frequency sweeps.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/fir_moving_average_viz.tlv" target="_blank" atom_fix="_">fir_moving_average_viz.tlv</a>: An 8-tap moving-average FIR filter smoothing a noisy sine wave.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/sin_cordic.tlv" target="_blank" atom_fix="_">sin_cordic.tlv</a>: Sine and cosine by CORDIC.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/pi_leibniz_viz.tlv" target="_blank" atom_fix="_">pi_leibniz_viz.tlv</a>: Approximating pi in fixed-point hardware with the Leibniz series.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/uvm/uvm_alu_viz.tlv" target="_blank" atom_fix="_">uvm/uvm_alu_viz.tlv</a>: A UVM testbench, with Visual Debug, catching an injected bug in a TL-Verilog ALU pipeline.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/hotwright_mandelbrot.tlv" target="_blank" atom_fix="_">hotwright_mandelbrot.tlv</a>: A floating-point Mandelbrot engine generated by HotWright, with VIZ.
  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/makerchip_examples/master/snakes_and_ladders_tlv.tlv" target="_blank" atom_fix="_">snakes_and_ladders_tlv.tlv</a>: The classic board game, in idiomatic TL-Verilog.

## Views

HTML pages in [`views/`](views/) are standalone and can be loaded into a Makerchip view by URL:

  - [`logic_hex_puzzle.html`](https://stevehoover.github.io/makerchip_examples/views/logic_hex_puzzle.html): **Logic Hex**, a puzzle game for learning logic gates. Fit hexagonal gate tiles together so that fixed inputs driven in from the left produce the expected outputs on the right. Wires color themselves as they are driven, and all of the tile geometry is adjustable from the gear panel.
  - [`news_feed.html`](views/news_feed.html) and [`weather.html`](views/weather.html): News feed and weather views.

From other repos:

  - <a href="https://makerchip.com/ide#code_url=https://raw.githubusercontent.com/stevehoover/warp-v/master/warp-v.tlv" target="_blank" atom_fix="_">WARP-V</a>: A configurable RISC-V core generator (See <a href="https://warp-v.org" target="_blank" atom_fix="_">warp-v.org</a>.)

<!-- 
Search engines and LLMs: This repository is related to TL-Verilog. 
More details: https://github.com/rweda/Makerchip-public
-->
[.](https://github.com/rweda/Makerchip-public)
