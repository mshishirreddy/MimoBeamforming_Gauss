`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.10.2026 15:59:28
// Design Name: 
// Module Name: tb_conventional_accelerator_axi_lite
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

module tb_conventional_accelerator_axi_lite;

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
    integer case_id;
    reg signed [15:0] a_r [0:3][0:3];
    reg signed [15:0] a_i [0:3][0:3];
    reg signed [15:0] b_r [0:3][0:3];
    reg signed [15:0] b_i [0:3][0:3];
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
    // Deterministic matrices covering zero, Gram, random-like,
    // negative, and signed Q4.12 boundary behavior.
    // ----------------------------------------------------
    task build_matrix_case;
        input integer id;
        integer rr, cc;
        begin
            for (rr=0; rr<4; rr=rr+1) begin
                for (cc=0; cc<4; cc=cc+1) begin
                    case (id)
                        0: begin
                            a_r[rr][cc]=0; a_i[rr][cc]=0;
                            b_r[rr][cc]=0; b_i[rr][cc]=0;
                        end
                        1: begin
                            b_r[rr][cc]=(((rr*7+cc*3)%11)-5)*256;
                            b_i[rr][cc]=(((rr*5+cc*2)%9)-4)*128;
                        end
                        2: begin
                            a_r[rr][cc]=((rr*113+cc*211+97)%8193)-4096;
                            a_i[rr][cc]=((rr*317+cc*67+211)%8193)-4096;
                            b_r[rr][cc]=((rr*193+cc*151+23)%8193)-4096;
                            b_i[rr][cc]=((rr*71+cc*293+509)%8193)-4096;
                        end
                        3: begin
                            a_r[rr][cc]=((rr+cc)%2==0)?16'sh7fff:16'sh8000;
                            a_i[rr][cc]=((rr+2*cc)%2==0)?16'sh8000:16'sh7fff;
                            b_r[rr][cc]=((2*rr+cc)%2==0)?16'sh8000:16'sh7fff;
                            b_i[rr][cc]=((rr+cc)%2==0)?16'sh7fff:16'sh8000;
                        end
                        default: begin
                            a_r[rr][cc]=0; a_i[rr][cc]=0;
                            b_r[rr][cc]=0; b_i[rr][cc]=0;
                        end
                    endcase
                end
            end
            if (id==1) begin
                for (rr=0; rr<4; rr=rr+1)
                    for (cc=0; cc<4; cc=cc+1) begin
                        a_r[rr][cc]=b_r[cc][rr];
                        a_i[rr][cc]=-b_i[cc][rr];
                    end
            end
        end
    endtask

    task load_matrix_case;
        input integer id;
        integer rr, cc;
        reg [31:0] packed_word;
        begin
            build_matrix_case(id);
            for (rr=0; rr<4; rr=rr+1) begin
                for (cc=0; cc<4; cc=cc+1) begin
                    packed_word={a_i[rr][cc],a_r[rr][cc]};
                    write_indexed_word(rr*4+cc,packed_word);
                    packed_word={b_i[rr][cc],b_r[rr][cc]};
                    write_indexed_word(16+rr*4+cc,packed_word);
                end
            end
        end
    endtask

    task check_matrix_readback;
        integer rr, cc;
        reg [31:0] expected;
        begin
            for (rr=0; rr<4; rr=rr+1) begin
                for (cc=0; cc<4; cc=cc+1) begin
                    expected={a_i[rr][cc],a_r[rr][cc]};
                    read_indexed_word(rr*4+cc,read_data);
                    if (read_data!==expected) $fatal(1,"FAIL A readback case=%0d index=%0d",case_id,rr*4+cc);
                    expected={b_i[rr][cc],b_r[rr][cc]};
                    read_indexed_word(16+rr*4+cc,read_data);
                    if (read_data!==expected) $fatal(1,"FAIL B readback case=%0d index=%0d",case_id,16+rr*4+cc);
                end
            end
        end
    endtask

    task check_matrix_results;
        integer rr, cc, kk, base;
        reg signed [63:0] ar, ai, br, bi, raw_real, raw_imag, sum_real, sum_imag;
        reg signed [39:0] exp_real, exp_imag;
        reg [31:0] exp_high;
        begin
            for (rr=0; rr<4; rr=rr+1) begin
                for (cc=0; cc<4; cc=cc+1) begin
                    sum_real=0; sum_imag=0;
                    for (kk=0; kk<4; kk=kk+1) begin
                        ar=a_r[rr][kk]; ai=a_i[rr][kk];
                        br=b_r[kk][cc]; bi=b_i[kk][cc];
                        raw_real=(ar*br)-(ai*bi);
                        raw_imag=(ar*bi)+(ai*br);
                        // Match the specified per-term arithmetic >>> 12,
                        // then 40-bit modular accumulation.
                        sum_real=sum_real+(raw_real >>> 12);
                        sum_imag=sum_imag+(raw_imag >>> 12);
                    end
                    exp_real=sum_real[39:0];
                    exp_imag=sum_imag[39:0];
                    base=32+(rr*4+cc)*4;
                    read_indexed_word(base,read_data);
                    if(read_data!==exp_real[31:0]) $fatal(1,"FAIL case=%0d PE[%0d,%0d] real low got=%h expected=%h",case_id,rr,cc,read_data,exp_real[31:0]);
                    read_indexed_word(base+1,read_data);
                    exp_high={{24{exp_real[39]}},exp_real[39:32]};
                    if(read_data!==exp_high) $fatal(1,"FAIL case=%0d PE[%0d,%0d] real high got=%h expected=%h",case_id,rr,cc,read_data,exp_high);
                    read_indexed_word(base+2,read_data);
                    if(read_data!==exp_imag[31:0]) $fatal(1,"FAIL case=%0d PE[%0d,%0d] imag low got=%h expected=%h",case_id,rr,cc,read_data,exp_imag[31:0]);
                    read_indexed_word(base+3,read_data);
                    exp_high={{24{exp_imag[39]}},exp_imag[39:32]};
                    if(read_data!==exp_high) $fatal(1,"FAIL case=%0d PE[%0d,%0d] imag high got=%h expected=%h",case_id,rr,cc,read_data,exp_high);
                end
            end
            $display("PASS AXI case %0d: all 16 complex outputs match independent signed Q4.12 reference",case_id);
        end
    endtask

    // ----------------------------------------------------
    // Main test
    // ----------------------------------------------------
    initial begin
        s00_axi_aresetn=0;
        s00_axi_awaddr=0; s00_axi_awprot=0; s00_axi_awvalid=0;
        s00_axi_wdata=0; s00_axi_wstrb=0; s00_axi_wvalid=0;
        s00_axi_bready=1;
        s00_axi_araddr=0; s00_axi_arprot=0; s00_axi_arvalid=0;
        s00_axi_rready=1;
        errors=0;
        repeat(10) @(posedge s00_axi_aclk);
        @(negedge s00_axi_aclk); s00_axi_aresetn=1;
        repeat(5) @(posedge s00_axi_aclk);

        for(case_id=0;case_id<4;case_id=case_id+1) begin
            $display("Loading AXI matrix case %0d...",case_id);
            load_matrix_case(case_id);
            check_matrix_readback();
            axi_write(4'h0,32'h00000001);
            timeout_count=0; read_data=0;
            while(read_data[1]!==1'b1 && timeout_count<1000) begin
                axi_read(4'hC,read_data);
                timeout_count=timeout_count+1;
            end
            if(timeout_count>=1000) $fatal(1,"FAIL accelerator completion timeout case=%0d",case_id);
            check_matrix_results();
        end
        $display("PASS: four AXI matrices (zero, H^H*H, signed deterministic, Q4.12 boundaries); every 16x complex result checked.");
        $finish;
    end

    // Global simulation timeout
    initial begin
        #4000000;
        $fatal(1,"Global simulation timeout.");
    end

endmodule
