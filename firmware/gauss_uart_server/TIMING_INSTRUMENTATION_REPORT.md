# Gauss accelerator timing instrumentation report

Date: 2026-11-02  
Application: `C:\FPGA\Minipro\vitis_workspac\gauss_accelerator_test`  
Active platform: `gauss_accelerator`, standalone domain `standalone_ps7_cortexa9_0`

## Verified timer

The active generated BSP defines `XPAR_CPU_CORTEXA9_0_CPU_CLK_FREQ_HZ` as
`666666687` Hz in `gauss_accelerator/export/gauss_accelerator/sw/gauss_accelerator/standalone_ps7_cortexa9_0/bspinclude/include/xparameters.h`.
Its `xtime_l.h` aliases that value as `XPAR_CPU_CORTEXA9_CORE_CLOCK_FREQ_HZ`
and defines `COUNTS_PER_SECOND` as the core clock divided by two for the Zynq
Cortex-A9 Global Timer. The integer timer rate is therefore **333333343 Hz**.
The matching standalone `xtime_l.c` implementation reads the Global Timer
counter's high and low registers. `XTime_GetTime()` is the counter used by the
application.

Conversions below use `ticks * 1000000 / 333333343` with floating-point
arithmetic.

## Current hardware measurement

The values below were read from the corrected firmware after the randomized
`gauss_hil_test("COM8")` transaction completed successfully. The CPU was
halted afterward in the UART receive wait so the timing globals could be read
over JTAG. At that point `g_timing_valid` was 1 and
`g_accel_timeout_count` was 0.

| Measurement | Ticks | Microseconds |
|---|---:|---:|
| Input register writes | 6,304 | 18.9120 |
| Start command through done detection | 306 | 0.9180 |
| Result register reads and packing | 9,684 | 29.0520 |
| Total transaction | 16,347 | 49.0410 |
| Input end to start command timestamp gap | 20 | 0.0600 |
| Done detection to first output read timestamp gap | 33 | 0.0990 |

Arithmetic check:

```text
input + start-to-done + output = 6304 + 306 + 9684 = 16294 ticks
inter-phase gaps                = 20 + 33 = 53 ticks
phase sum + gaps                = 16294 + 53 = 16347 ticks
total transaction               = 16347 ticks
```

The phase measurements are intentionally separate intervals, so their sum
alone is 53 ticks shorter than the total. The two gap counters account for the
time between the specified boundaries exactly in this captured transaction.

## Measurement boundaries

- **Input:** The first input word is prepared before timing starts. The input
  timer starts immediately before `writeword(0, ...)` and ends immediately
  after the 32nd input word write. AXI-Lite index and data accesses are included.
- **Start-to-done:** Starts immediately before the control-register start write
  and ends as soon as the firmware detects `STATUS_DONE`. The start-register
  write and software status polling are included.
- **Output:** Starts immediately before the first result-register read and ends
  immediately after the last result word is read and packed into the response
  buffer. AXI-Lite accesses and software packing are included.
- **Total:** Starts immediately before the first input-register write and ends
  immediately after the final result read and packing.
- UART receive, header/CRC processing, response transmission, MATLAB processing,
  and MATLAB delays are outside these intervals. These are PS-side AXI-Lite
  register-access intervals; they do not represent only raw physical data
  transfer time.

The gaps are also captured as `g_input_to_start_gap_ticks` and
`g_completion_to_output_gap_ticks`. Thus the checked identity is
`input + start_to_done + output + both_gaps == total`.

## Previously observed debugger values

The values in the task were historical debugger observations, not values from
the current MATLAB run. At the verified timer rate, their calculated times are:

| Measurement | Previously observed ticks | Calculated microseconds |
|---|---:|---:|
| Input | 6,481 | 19.4430 |
| Start-to-done | 253 | 0.7590 |
| Output | 9,523 | 28.5690 |
| Total | 16,278 | 48.8340 |

Their phase sum is 16,257 ticks, leaving the reported **21-tick** difference.
In the original code, input ended at `t_inputs_done` and start timing began at a
separate counter read immediately before the start write. Output timing began
at `t_compute_done`. The 21 ticks are the input-to-start interval between those
two timestamp reads. The total correctly includes that interval; the three
phase counters did not. No previous value was treated as a current sample.

## Source changes and retrieval

`src/main.c` now places the timestamps at the requested register-access
boundaries and publishes the two inter-phase gap counters. The fixed-point
math, register map, request/response bytes, CRC, matrix dimensions, and RTL are
unchanged. A pre-edit copy is kept at
`src/main.c.pre_timing_boundary_fix_20261102.bak`.

Specific boundary corrections from the prior source:

- The first input word is prepared before the timer; the input timer starts
  immediately before its first register write. The final input write is now
  followed directly by the input-end timestamp, without loop-exit overhead.
- The completion timestamp is taken in the `STATUS_DONE` branch as soon as
  completion is detected.
- Output timing now starts immediately before the first result read. The final
  output word is read and packed explicitly before the output-end timestamp.
- The two gaps are published separately. They explain why the three phase
  durations do not, by themselves, add to total transaction time.

The existing globals are a debugger-readable snapshot; no UART response fields
or MATLAB expectations were changed. To retrieve the most recent successful
transaction without pausing the processor during MATLAB's five-second serial
read timeout:

1. Run the HIL test to completion and confirm `OVERALL PASS`.
2. In the Vitis XSCT console connected to the board, select Cortex-A9 core 0,
   halt it, and read the timing block:

   ```tcl
   connect -url tcp:localhost:3121
   targets
   targets -set 2
   stop
   mrd 0x00108070 14
   ```

   For the built ELF in this workspace, the verified symbol addresses are:
   `g_input_ticks=0x00108070`, `g_start_to_done_ticks=0x00108078`,
   `g_output_ticks=0x00108080`, `g_total_transaction_ticks=0x00108088`,
   `g_input_to_start_gap_ticks=0x00108090`,
   `g_completion_to_output_gap_ticks=0x00108098`,
   `g_timing_valid=0x001080a0`, and `g_accel_timeout_count=0x001080a4`.
   Each `u64` is printed as two 32-bit words, low word first. Recheck addresses
   with `arm-none-eabi-nm -g Debug/gauss_accelerator_test.elf` after any build
   that changes the link layout.
3. Resume the processor with `con` so the firmware can accept the next request.

An alternative is a breakpoint on the response call at the end of `main()`,
then reading the globals in Expressions. This pauses the CPU before the UART
response; resume promptly, since the existing MATLAB receive timeout is five
seconds.

## Build and test reproduction

1. Open Vitis 2022.1 and use workspace
   `C:\FPGA\Minipro\vitis_workspac` (the originally supplied
   `vitis_workspace` path does not exist on this machine).
2. Build application `gauss_accelerator_test` in the `Debug` configuration.
   It targets platform `gauss_accelerator`, domain
   `standalone_ps7_cortexa9_0`. The final corrected source, including the
   timestamp immediately after the final input write, was compiled and linked
   with the Vitis 2022.1 ARM GCC toolchain, generated BSP includes/libraries,
   `src/lscript.ld`, and the project's Debug flags (`-O0 -g3`). The resulting
   `Debug/gauss_accelerator_test.elf` built successfully.
3. Load the ELF onto `ps7_cortexa9_0` / Cortex-A9 core 0. The existing
   accelerator bitstream was already programmed; no bitstream or platform
   regeneration was needed.
4. In MATLAB R2023a, run:

   ```matlab
   addpath('C:\FPGA\Minipro\gauss_hil');
   gauss_hil_test("COM8");
   ```

   On the final corrected ELF the test reported `OVERALL PASS: All randomized
   tests passed.` The RTL-matched reference error was zero. After that
   successful run, Cortex-A9 core 0 was halted in the UART receive wait (not at
   a breakpoint) and the timing block was read by XSCT. `g_timing_valid` was 1
   and `g_accel_timeout_count` was 0. The CPU was resumed afterward.

The final raw JTAG words were: input `0x18A0` (6304), start-to-done `0x132`
(306), output `0x25D4` (9684), total `0x3FDB` (16347), input gap `0x14` (20),
completion-to-output gap `0x21` (33), timing-valid `1`, timeout count `0`.

## Breakpoint finding and limits

At inspection time, the active XSCT target was Cortex-A9 core 0 and `bpstatus`
reported **no breakpoints set**. The checked-in Vitis launch configuration
selects `ps7_cortexa9_0`, but its stored breakpoint list is empty. This matches
the observed behavior: MATLAB can finish because the breakpoint was not
installed on the processor executing the firmware. With a breakpoint
installed at the response call, the processor does halt there and MATLAB waits
for the response; exceeding its five-second timeout causes a failed HIL run.

The timing values are one hardware sample for one randomized matrix request;
AXI-Lite and software overhead are included as defined above. They are not a
statistical characterization across repeated trials. The successful result
verifies the corrected timing instrumentation build and current board test, but
the historical debugger values remain only historical observations.
