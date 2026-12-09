`timescale 1ns/1ps

module async_fifo_tb;
    localparam integer DATA_WIDTH = 8;
    localparam integer ADDR_WIDTH = 3;

    reg                   wclk = 1'b0, rclk = 1'b0;
    reg                   wrst_n = 1'b0, rrst_n = 1'b0;
    reg                   wr_en = 1'b0, rd_en = 1'b0;
    reg  [DATA_WIDTH-1:0] wdata = 8'h00;
    wire                  wfull, rempty;
    wire [DATA_WIDTH-1:0] rdata;

    integer w_half_period = 5;
    integer r_half_period = 7;

    always #(w_half_period) wclk = ~wclk;
    always #(r_half_period) rclk = ~rclk;

    initial begin
        #500000;
        $display("FAIL [TIMEOUT]: async_fifo_tb exceeded 500us");
        $fatal(1);
    end

    async_fifo #(.DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) dut (
        .wclk(wclk), .wrst_n(wrst_n), .wr_en(wr_en), .wdata(wdata), .wfull(wfull),
        .rclk(rclk), .rrst_n(rrst_n), .rd_en(rd_en), .rdata(rdata), .rempty(rempty)
    );

    reg [7:0] sb_mem [0:1023];
    integer   sb_wr_idx = 0, sb_rd_idx = 0, seed = 32'h9876_5432;

    task reset_fifo;
        begin
            wrst_n = 1'b0; rrst_n = 1'b0; wr_en = 1'b0; rd_en = 1'b0;
            sb_wr_idx = 0; sb_rd_idx = 0;
            #40;
            wrst_n = 1'b1; rrst_n = 1'b1;
            repeat (4) @(posedge wclk);
            repeat (4) @(posedge rclk);
        end
    endtask

    task run_phase(input integer w_hp, input integer r_hp, input integer num_writes);
        integer sent;
        reg [7:0] next_byte;
        begin
            w_half_period = w_hp;
            r_half_period = r_hp;
            reset_fifo();
            if (!rempty || wfull) $fatal(1);
            sent = 0;
            fork
                begin
                    while (sent < num_writes) begin
                        @(negedge wclk);
                        seed = seed * 32'h41C6_4E6D + 32'h3039;
                        if (!wfull && seed[0]) begin
                            next_byte = sent[7:0] ^ 8'hA5;
                            wdata = next_byte; wr_en = 1'b1;
                            sb_mem[sb_wr_idx] = next_byte;
                            sb_wr_idx = sb_wr_idx + 1;
                            sent = sent + 1;
                        end else begin
                            wr_en = (wfull && seed[1]) ? 1'b1 : 1'b0;
                        end
                    end
                    @(negedge wclk); wr_en = 1'b0;
                end
                begin
                    while (sb_rd_idx < num_writes) begin
                        @(negedge rclk);
                        if (!rempty) begin
                            rd_en = 1'b1;
                            @(posedge rclk); #1;
                            if (rdata !== sb_mem[sb_rd_idx]) begin
                                $display("FAIL idx=%0d got=0x%02h exp=0x%02h", sb_rd_idx, rdata, sb_mem[sb_rd_idx]);
                                $fatal(1);
                            end
                            sb_rd_idx = sb_rd_idx + 1;
                        end else rd_en = 1'b0;
                    end
                    @(negedge rclk); rd_en = 1'b0;
                end
            join
        end
    endtask

    initial begin
        $dumpfile("async_fifo_tb.vcd");
        $dumpvars(0, async_fifo_tb);
        run_phase(5, 9, 80);
        run_phase(10, 4, 80);
        run_phase(7, 11, 80);
        $display("ALL ASYNC FIFO CDC TESTS PASSED (240 cross-domain transfers verified)");
        $finish;
    end
endmodule
