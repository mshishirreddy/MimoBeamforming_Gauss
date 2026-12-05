`timescale 1 ns / 1 ps

module gauss_accelerator_axi_lite_v1_0_S00_AXI #(
    parameter integer C_S_AXI_DATA_WIDTH = 32,
    parameter integer C_S_AXI_ADDR_WIDTH = 4
)(
    input wire S_AXI_ACLK,
    input wire S_AXI_ARESETN,
    input wire [C_S_AXI_ADDR_WIDTH-1:0] S_AXI_AWADDR,
    input wire [2:0] S_AXI_AWPROT,
    input wire S_AXI_AWVALID,
    output wire S_AXI_AWREADY,
    input wire [C_S_AXI_DATA_WIDTH-1:0] S_AXI_WDATA,
    input wire [(C_S_AXI_DATA_WIDTH/8)-1:0] S_AXI_WSTRB,
    input wire S_AXI_WVALID,
    output wire S_AXI_WREADY,
    output wire [1:0] S_AXI_BRESP,
    output wire S_AXI_BVALID,
    input wire S_AXI_BREADY,
    input wire [C_S_AXI_ADDR_WIDTH-1:0] S_AXI_ARADDR,
    input wire [2:0] S_AXI_ARPROT,
    input wire S_AXI_ARVALID,
    output wire S_AXI_ARREADY,
    output wire [C_S_AXI_DATA_WIDTH-1:0] S_AXI_RDATA,
    output wire [1:0] S_AXI_RRESP,
    output wire S_AXI_RVALID,
    input wire S_AXI_RREADY
);

    // Register map: 0x0 CONTROL, 0x4 DATA, 0x8 INDEX, 0xC STATUS.
    // DATA words 0..15 = A row-major, 16..31 = B row-major.
    // DATA words 32..95 = results; each PE uses real-low, real-high,
    // imag-low, imag-high (40-bit signed values, upper word sign-extended).
    // Packed input word = {imag[15:0], real[15:0]}.

    reg [C_S_AXI_ADDR_WIDTH-1:0] awaddr_hold;
    reg [31:0] wdata_hold;
    reg [3:0] wstrb_hold;
    reg aw_pending, w_pending;
    reg bvalid_reg;
    reg rvalid_reg;
    reg [C_S_AXI_ADDR_WIDTH-1:0] araddr_hold;
    reg [31:0] rdata_reg;

    wire aw_take = S_AXI_AWVALID && S_AXI_AWREADY;
    wire w_take  = S_AXI_WVALID  && S_AXI_WREADY;
    wire have_aw = aw_pending || aw_take;
    wire have_w  = w_pending  || w_take;
    wire [C_S_AXI_ADDR_WIDTH-1:0] write_addr = aw_pending ? awaddr_hold : S_AXI_AWADDR;
    wire [31:0] write_data = w_pending ? wdata_hold : S_AXI_WDATA;
    wire [3:0] write_strb = w_pending ? wstrb_hold : S_AXI_WSTRB;
    wire write_commit = have_aw && have_w && !bvalid_reg;
    wire start_commit = write_commit && (write_addr[3:2] == 2'd0) && write_strb[0] && write_data[0];

    assign S_AXI_AWREADY = S_AXI_ARESETN && !aw_pending && !bvalid_reg;
    assign S_AXI_WREADY  = S_AXI_ARESETN && !w_pending  && !bvalid_reg;
    assign S_AXI_BVALID  = bvalid_reg;
    assign S_AXI_BRESP   = 2'b00;
    assign S_AXI_ARREADY = S_AXI_ARESETN && !rvalid_reg;
    assign S_AXI_RVALID  = rvalid_reg;
    assign S_AXI_RDATA   = rdata_reg;
    assign S_AXI_RRESP   = 2'b00;

    reg [31:0] matrix_words [0:31];
    reg [31:0] index_reg;
    reg busy, done;
    reg [39:0] result_real [0:15];
    reg [39:0] result_imag [0:15];
    integer n;
    integer b;

    // Systolic array buses. Each input lane is one signed Q4.12 value.
    reg [63:0] a_real_bus, a_imag_bus, b_real_bus, b_imag_bus;
    wire [639:0] c_real_bus, c_imag_bus;
    reg array_reset;
    wire accumulate_enable;

    complex_systolic_array_4x4_conventional_scheduled #(
        .DATA_WIDTH(16), .FRAC_WIDTH(12), .ACC_WIDTH(40)
    ) accelerator_array (
        .clk(S_AXI_ACLK),
        .reset(array_reset),
        .feed_valid(accumulate_enable),
        .a_real(a_real_bus), .a_imag(a_imag_bus),
        .b_real(b_real_bus), .b_imag(b_imag_bus),
        .c_real(c_real_bus), .c_imag(c_imag_bus)
    );

    localparam [2:0] ST_IDLE  = 3'd0,
                     ST_RST1  = 3'd1,
                     ST_RST2  = 3'd2,
                     ST_FEED  = 3'd3,
                     ST_DRAIN = 3'd4,
                     ST_STORE = 3'd5;
    reg [2:0] state;
    assign accumulate_enable = (state == ST_FEED);
    reg [2:0] feed_k;
    reg [5:0] drain_count;
    // Six systolic hops to PE33, one term-register cycle, one accumulate cycle.
    localparam [5:0] ARRAY_DRAIN_CYCLES = 6'd8;
    integer r;
    integer c;

    // Feed one k term per cycle: A's rows and B's columns.
    always @* begin
        a_real_bus = 64'd0;
        a_imag_bus = 64'd0;
        b_real_bus = 64'd0;
        b_imag_bus = 64'd0;
        for (r = 0; r < 4; r = r + 1) begin
            a_real_bus[r*16 +: 16] = matrix_words[r*4 + feed_k][15:0];
            a_imag_bus[r*16 +: 16] = matrix_words[r*4 + feed_k][31:16];
        end
        for (c = 0; c < 4; c = c + 1) begin
            b_real_bus[c*16 +: 16] = matrix_words[16 + feed_k*4 + c][15:0];
            b_imag_bus[c*16 +: 16] = matrix_words[16 + feed_k*4 + c][31:16];
        end
    end


    // Independent AXI-Lite address/data capture supports AW and W arriving
    // on different cycles. One outstanding write and one outstanding read.
    always @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            awaddr_hold <= {C_S_AXI_ADDR_WIDTH{1'b0}};
            wdata_hold <= 32'd0;
            wstrb_hold <= 4'd0;
            aw_pending <= 1'b0;
            w_pending <= 1'b0;
            bvalid_reg <= 1'b0;
            rvalid_reg <= 1'b0;
            araddr_hold <= {C_S_AXI_ADDR_WIDTH{1'b0}};
            rdata_reg <= 32'd0;
            index_reg <= 32'd0;
            busy <= 1'b0;
            done <= 1'b0;
            state <= ST_IDLE;
            feed_k <= 3'd0;
            drain_count <= 6'd0;
            array_reset <= 1'b1;
            for (n = 0; n < 32; n = n + 1) matrix_words[n] <= 32'd0;
            for (n = 0; n < 16; n = n + 1) begin
                result_real[n] <= 40'd0;
                result_imag[n] <= 40'd0;
            end
        end else begin
            // AXI write channel capture.
            if (aw_take) begin
                awaddr_hold <= S_AXI_AWADDR;
                aw_pending <= 1'b1;
            end
            if (w_take) begin
                wdata_hold <= S_AXI_WDATA;
                wstrb_hold <= S_AXI_WSTRB;
                w_pending <= 1'b1;
            end
            if (write_commit) begin
                aw_pending <= 1'b0;
                w_pending <= 1'b0;
                bvalid_reg <= 1'b1;
                case (write_addr[3:2])
                    2'd0: begin // CONTROL: start is consumed by the FSM below
                    end
                    2'd1: begin // DATA write: matrix input memory only
                        if (index_reg < 32) begin
                            for (b = 0; b < 4; b = b + 1)
                                if (write_strb[b])
                                    matrix_words[index_reg[4:0]][b*8 +: 8] <= write_data[b*8 +: 8];
                        end
                    end
                    2'd2: begin // INDEX
                        for (b = 0; b < 4; b = b + 1)
                            if (write_strb[b]) index_reg[b*8 +: 8] <= write_data[b*8 +: 8];
                    end
                    default: begin end // STATUS is read-only
                endcase
            end
            if (bvalid_reg && S_AXI_BREADY) bvalid_reg <= 1'b0;

            // AXI read channel: capture read data on address handshake and
            // hold it unchanged until the master accepts it.
            if (S_AXI_ARVALID && S_AXI_ARREADY) begin
                araddr_hold <= S_AXI_ARADDR;
                rvalid_reg <= 1'b1;
                case (S_AXI_ARADDR[3:2])
                    2'd0: rdata_reg <= {30'd0, done, busy};
                    2'd1: begin
                        if (index_reg < 32) rdata_reg <= matrix_words[index_reg[4:0]];
                        else if (index_reg < 96) begin
                            case ((index_reg - 32) % 4)
                                0: rdata_reg <= result_real[(index_reg-32)/4][31:0];
                                1: rdata_reg <= {{24{result_real[(index_reg-32)/4][39]}}, result_real[(index_reg-32)/4][39:32]};
                                2: rdata_reg <= result_imag[(index_reg-32)/4][31:0];
                                3: rdata_reg <= {{24{result_imag[(index_reg-32)/4][39]}}, result_imag[(index_reg-32)/4][39:32]};
                            endcase
                        end else rdata_reg <= 32'd0;
                    end
                    2'd2: rdata_reg <= index_reg;
                    2'd3: rdata_reg <= {30'd0, done, busy};
                endcase
            end
            if (rvalid_reg && S_AXI_RREADY) rvalid_reg <= 1'b0;

            // Accelerator controller. Hold reset for two cycles, feed 4 terms,
            // allow the pipelined array to drain, then latch stable results.
            array_reset <= 1'b0;
            case (state)
                ST_IDLE: begin
                    array_reset <= 1'b1;
                    if (start_commit && !busy) begin
                        state <= ST_RST1;
                        busy <= 1'b1;
                        done <= 1'b0;
                        feed_k <= 3'd0;
                        drain_count <= 6'd0;
                    end
                end
                ST_RST1: begin
                    array_reset <= 1'b1;
                    state <= ST_RST2;
                end
                ST_RST2: begin
                    // Deassert the registered array reset as we enter FEED,
                    // so the first k=0 sample is accepted on the next edge.
                    array_reset <= 1'b0;
                    feed_k <= 3'd0;
                    state <= ST_FEED;
                end
                ST_FEED: begin
                    if (feed_k == 3'd3) begin
                        drain_count <= 6'd0;
                        state <= ST_DRAIN;
                    end else feed_k <= feed_k + 1'b1;
                end
                ST_DRAIN: begin
                    if (drain_count == (ARRAY_DRAIN_CYCLES - 1'b1)) state <= ST_STORE;
                    else drain_count <= drain_count + 1'b1;
                end
                ST_STORE: begin
                    for (n = 0; n < 16; n = n + 1) begin
                        result_real[n] <= c_real_bus[n*40 +: 40];
                        result_imag[n] <= c_imag_bus[n*40 +: 40];
                    end
                    busy <= 1'b0;
                    done <= 1'b1;
                    state <= ST_IDLE;
                end
                default: begin
                    state <= ST_IDLE;
                    busy <= 1'b0;
                end
            endcase
        end
    end
endmodule

    
