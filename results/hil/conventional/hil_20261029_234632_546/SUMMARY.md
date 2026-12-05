# Conventional UART HIL run

- Status: PASS
- Pass: 1
- Fail: 0
- Port: COM8
- Baud/framing: 115200 baud, 8-N-1, no flow control
- FPGA compute-only latency: unavailable; wire transaction time is logged separately
- FPGA programmed by harness: no

The MAT file contains the complete unmodified result structures. The CSV is a fixed-schema, one-row-per-test projection.

## Configuration

```json
{"mode":"hil","port":"COM8","baudRate":115200,"dataBits":8,"parity":"none","stopBits":1,"flowControl":"none","timeoutSeconds":5,"seed":2.0261029E+7,"requestedTestCount":1,"hardwareOperation":"UART transaction only; no programming"}
```

## Test 1

```json
{"TestId":"identity_times_signed_complex","Category":"physical HIL","Seed":null,"Status":"PASS","InputJSON":"{\"A_real_raw\":[[4096,0,0,0],[0,4096,0,0],[0,0,4096,0],[0,0,0,4096]],\"A_imag_raw\":[[0,0,0,0],[0,0,0,0],[0,0,0,0],[0,0,0,0]],\"B_real_raw\":[[4096,-2048,1024,256],[-512,2048,-3072,1024],[1536,-1024,4096,-256],[768,512,-2048,3072]],\"B_imag_raw\":[[-1024,512,2048,-4096],[256,-1536,512,1024],[-2048,3072,-512,768],[4096,-256,1024,-1536]]}","ExpectedJSON":"{\"real_accumulator_raw\":[[4096,-2048,1024,256],[-512,2048,-3072,1024],[1536,-1024,4096,-256],[768,512,-2048,3072]],\"imag_accumulator_raw\":[[-1024,512,2048,-4096],[256,-1536,512,1024],[-2048,3072,-512,768],[4096,-256,1024,-1536]]}","ActualJSON":"{\"real_accumulator_raw\":[[4096,-2048,1024,256],[-512,2048,-3072,1024],[1536,-1024,4096,-256],[768,512,-2048,3072]],\"imag_accumulator_raw\":[[-1024,512,2048,-4096],[256,-1536,512,1024],[-2048,3072,-512,768],[4096,-256,1024,-1536]]}","MaxAbsError":0,"ExecutionSeconds":0.2798168,"UARTRoundTripSeconds":0.16046,"FPGAComputeSeconds":null,"ErrorDetails":"Exact signed 40-bit raw result match.","ExecutionMode":"hil"}
```
