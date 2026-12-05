`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.10.2026 15:59:28
// Design Name: 
// Module Name: tb_gauss_accelerator_axi_lite
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


`timescale 1ns / 1ps

module tb_gauss_accelerator_axi_lite;

    reg         s00_axi_aclk;
    reg         s00_axi_aresetn;

    reg  [3:0]  s00_axi_awaddr;
    reg  [2:0]  s00_axi_awprot;
    reg         s00_axi_awvalid;
    wire        s00_axi_awready;

    reg  [31:0] s00_axi_wdata;
    reg  [3:0]  s00_axi_wstrb;
    reg         s00_axi_wvalid;
    wire        s00_axi_wready;

    wire [1:0]  s00_axi_bresp;
    wire        s00_axi_bvalid;
    reg         s00_axi_bready;

    reg  [3:0]  s00_axi_araddr;
    reg  [2:0]  s00_axi_arprot;
    reg         s00_axi_arvalid;
    wire        s00_axi_arready;

    wire [31:0] s00_axi_rdata;
    wire [1:0]  s00_axi_rresp;
    wire        s00_axi_rvalid;
    reg         s00_axi_rready;

    integer i, j, k;
    integer errors;
    integer timeout_count;
    integer expected_real;
    integer expected_imag;
    reg signed [39:0] expected_real_40;
    reg signed [39:0] expected_imag_40;
    reg [31:0] read_data;
    reg [31:0] expected_word;

    // Device under test
    gauss_accelerator_axi_lite_v1_0 #(
        .C_S00_AXI_DATA_WIDTH(32),
        .C_S00_AXI_ADDR_WIDTH(4)
    ) dut (
        .s00_axi_aclk    (s00_axi_aclk),
        .s00_axi_aresetn (s00_axi_aresetn),

        .s00_axi_awaddr  (s00_axi_awaddr),
        .s00_axi_awprot  (s00_axi_awprot),
        .s00_axi_awvalid (s00_axi_awvalid),
        .s00_axi_awready (s00_axi_awready),

        .s00_axi_wdata   (s00_axi_wdata),
        .s00_axi_wstrb   (s00_axi_wstrb),
        .s00_axi_wvalid  (s00_axi_wvalid),
        .s00_axi_wready  (s00_axi_wready),

        .s00_axi_bresp   (s00_axi_bresp),
        .s00_axi_bvalid  (s00_axi_bvalid),
        .s00_axi_bready  (s00_axi_bready),

        .s00_axi_araddr  (s00_axi_araddr),
        .s00_axi_arprot  (s00_axi_arprot),
        .s00_axi_arvalid (s00_axi_arvalid),
        .s00_axi_arready (s00_axi_arready),

        .s00_axi_rdata   (s00_axi_rdata),
        .s00_axi_rresp   (s00_axi_rresp),
        .s00_axi_rvalid  (s00_axi_rvalid),
        .s00_axi_rready  (s00_axi_rready)
    );

    // 100 MHz clock
    initial begin
        s00_axi_aclk = 1'b0;
        forever #5 s00_axi_aclk = ~s00_axi_aclk;
    end

    // ----------------------------------------------------
    // AXI-Lite write transaction
    // ----------------------------------------------------
    task axi_write;
        input [3:0] address;
        input [31:0] data;
        integer wait_count;
        begin
            // Address channel
            @(negedge s00_axi_aclk);
            s00_axi_awaddr  = address;
            s00_axi_awvalid = 1'b1;

            wait_count = 0;
            while (s00_axi_awready !== 1'b1 &&
                   wait_count < 100) begin
                @(posedge s00_axi_aclk);
                wait_count = wait_count + 1;
            end

            if (wait_count >= 100) begin
                $display("ERROR: AW timeout, address=%h", address);
                $fatal(1, "AXI write address timeout at %h", address);
            end

            @(posedge s00_axi_aclk);
            @(negedge s00_axi_aclk);
            s00_axi_awvalid = 1'b0;

            // Data channel
            s00_axi_wdata  = data;
            s00_axi_wstrb  = 4'b1111;
            s00_axi_wvalid = 1'b1;

            wait_count = 0;
            while (s00_axi_wready !== 1'b1 &&
                   wait_count < 100) begin
                @(posedge s00_axi_aclk);
                wait_count = wait_count + 1;
            end

            if (wait_count >= 100) begin
                $display("ERROR: W timeout, address=%h", address);
                $fatal(1, "AXI write data timeout at %h", address);
            end

            @(posedge s00_axi_aclk);
            @(negedge s00_axi_aclk);
            s00_axi_wvalid = 1'b0;

            // Response channel
            wait_count = 0;
            while (s00_axi_bvalid !== 1'b1 &&
                   wait_count < 100) begin
                @(posedge s00_axi_aclk);
                wait_count = wait_count + 1;
            end

            if (wait_count >= 100) begin
                $display("ERROR: B response timeout, address=%h",
                         address);
                $fatal(1, "AXI write response timeout at %h", address);
            end

            @(negedge s00_axi_aclk);
        end
    endtask

    // ----------------------------------------------------
    // AXI-Lite read transaction
    // ----------------------------------------------------
    task axi_read;
        input [3:0] address;
        output [31:0] data;
        integer wait_count;
        begin
            @(negedge s00_axi_aclk);
            s00_axi_araddr  = address;
            s00_axi_arvalid = 1'b1;

            wait_count = 0;
            while (s00_axi_arready !== 1'b1 &&
                   wait_count < 100) begin
                @(posedge s00_axi_aclk);
                wait_count = wait_count + 1;
            end

            if (wait_count >= 100) begin
                $display("ERROR: AR timeout, address=%h", address);
                $fatal(1, "AXI read address timeout at %h", address);
            end

            @(posedge s00_axi_aclk);
            @(negedge s00_axi_aclk);
            s00_axi_arvalid = 1'b0;

            wait_count = 0;
            while (s00_axi_rvalid !== 1'b1 &&
                   wait_count < 100) begin
                @(posedge s00_axi_aclk);
                wait_count = wait_count + 1;
            end

            if (wait_count >= 100) begin
                $display("ERROR: R data timeout, address=%h", address);
                $fatal(1, "AXI read data timeout at %h", address);
            end

            data = s00_axi_rdata;

            @(negedge s00_axi_aclk);
        end
    endtask

    // ----------------------------------------------------
    // Write matrix/result index and access DATA register
    // ----------------------------------------------------
    task write_indexed_word;
        input [31:0] index_value;
        input [31:0] word_value;
        begin
            axi_write(4'h8, index_value);
            axi_write(4'h4, word_value);
        end
    endtask

    task read_indexed_word;
        input [31:0] index_value;
        output [31:0] word_value;
        begin
            axi_write(4'h8, index_value);
            axi_read(4'h4, word_value);
        end
    endtask

    // ----------------------------------------------------
    // Main test
    // ----------------------------------------------------
    initial begin
        s00_axi_aresetn = 1'b0;

        s00_axi_awaddr  = 0;
        s00_axi_awprot  = 0;
        s00_axi_awvalid = 0;

        s00_axi_wdata   = 0;
        s00_axi_wstrb   = 0;
        s00_axi_wvalid  = 0;

        s00_axi_bready  = 1'b1;

        s00_axi_araddr  = 0;
        s00_axi_arprot  = 0;
        s00_axi_arvalid = 0;

        s00_axi_rready  = 1'b1;

        errors = 0;

        repeat (10) @(posedge s00_axi_aclk);
        @(negedge s00_axi_aclk);
        s00_axi_aresetn = 1'b1;

        repeat (5) @(posedge s00_axi_aclk);

        // Load A(i,k) = (k+1) + j(i+1)
        $display("Loading matrix A...");

        for (i = 0; i < 4; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin
                write_indexed_word(
                    i*4 + j,
                    (((i+1)*4096) << 16) |
                    ((j+1)*4096)
                );
            end
        end

        // Load B(k,j) = (j+1) + j(k+1)
        $display("Loading matrix B...");

        for (i = 0; i < 4; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin
                write_indexed_word(
                    16 + i*4 + j,
                    (((i+1)*4096) << 16) |
                    ((j+1)*4096)
                );
            end
        end

        // Read every matrix word back before starting the accelerator.
        $display("Verifying all matrix words...");
        for (i = 0; i < 32; i = i + 1) begin
            if (i < 16)
                k = i;
            else
                k = i - 16;
            expected_word = (((k/4 + 1) * 4096) << 16) |
                           ((k%4 + 1) * 4096);
            read_indexed_word(i, read_data);
            if (read_data !== expected_word) begin
                $display("FAIL matrix index %0d: expected %08h got %08h",
                         i, expected_word, read_data);
                errors = errors + 1;
            end
        end
        if (errors != 0)
            $fatal(1, "Matrix readback failed with %0d errors", errors);
        $display("PASS: all 32 input matrix words read back correctly.");

        // Start accelerator
        $display("Starting accelerator...");
        axi_write(4'h0, 32'h00000001);

        // Poll STATUS bit 1
        $display("Waiting for accelerator...");

        read_data = 0;
        timeout_count = 0;

        while (read_data[1] !== 1'b1 &&
               timeout_count < 1000) begin
            axi_read(4'hC, read_data);
            timeout_count = timeout_count + 1;
        end

        if (timeout_count >= 1000) begin
            $display("ERROR: Accelerator completion timeout.");
            $fatal(1, "Accelerator completion timeout after %0d polls", timeout_count);
        end

        $display("Accelerator completed.");
        $display("Checking results...");

        // Results: 4 words per PE:
        // real low, real high, imag low, imag high
        for (i = 0; i < 4; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin

                k = 32 + (i*4 + j)*4;

                expected_real = (j-i)*10*4096;
                expected_imag = (30+4*(i+1)*(j+1))*4096;
                expected_real_40 = expected_real;
                expected_imag_40 = expected_imag;

                // Real low word
                read_indexed_word(k, read_data);

                if (read_data !== expected_real[31:0]) begin
                    $display(
                        "FAIL PE[%0d,%0d] REAL_LOW: expected %h got %h",
                        i, j, expected_real[31:0], read_data
                    );
                    errors = errors + 1;
                end

                // Real upper word: sign extension of 40-bit value
                read_indexed_word(k+1, read_data);

                if (read_data !==
                    {{24{expected_real_40[39]}}, expected_real_40[39:32]}) begin
                    $display(
                        "FAIL PE[%0d,%0d] REAL_HIGH: expected %h got %h",
                        i, j,
                        {{24{expected_real_40[39]}}, expected_real_40[39:32]},
                        read_data
                    );
                    errors = errors + 1;
                end

                // Imaginary low word
                read_indexed_word(k+2, read_data);

                if (read_data !== expected_imag[31:0]) begin
                    $display(
                        "FAIL PE[%0d,%0d] IMAG_LOW: expected %h got %h",
                        i, j, expected_imag[31:0], read_data
                    );
                    errors = errors + 1;
                end

                // Imaginary upper word
                read_indexed_word(k+3, read_data);

                if (read_data !==
                    {{24{expected_imag_40[39]}}, expected_imag_40[39:32]}) begin
                    $display(
                        "FAIL PE[%0d,%0d] IMAG_HIGH: expected %h got %h",
                        i, j,
                        {{24{expected_imag_40[39]}}, expected_imag_40[39:32]},
                        read_data
                    );
                    errors = errors + 1;
                end

                $display(
                    "PE[%0d,%0d] expected REAL=%0d IMAG=%0d",
                    i, j, expected_real, expected_imag
                );
            end
        end

        if (errors == 0)
            $display("PASS: All accelerator results matched.");
        else
            $fatal(1, "FAIL: %0d result mismatches detected.", errors);

        $finish;
    end

    // Global simulation timeout
    initial begin
        #2000000;
        $fatal(1, "Global simulation timeout.");
    end

endmodule

