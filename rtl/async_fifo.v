`timescale 1ns/1ps

module async_fifo #(
    parameter integer DATA_WIDTH = 8,
    parameter integer ADDR_WIDTH = 4
) (
    input  wire                  wclk,
    input  wire                  wrst_n,
    input  wire                  wr_en,
    input  wire [DATA_WIDTH-1:0] wdata,
    output reg                   wfull,
    input  wire                  rclk,
    input  wire                  rrst_n,
    input  wire                  rd_en,
    output reg  [DATA_WIDTH-1:0] rdata,
    output reg                   rempty
);
    localparam integer DEPTH = 1 << ADDR_WIDTH;
    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    reg wrst_s1, wrst_sync_n;
    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wrst_s1 <= 1'b0; wrst_sync_n <= 1'b0;
        end else begin
            wrst_s1 <= 1'b1; wrst_sync_n <= wrst_s1;
        end
    end

    reg rrst_s1, rrst_sync_n;
    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rrst_s1 <= 1'b0; rrst_sync_n <= 1'b0;
        end else begin
            rrst_s1 <= 1'b1; rrst_sync_n <= rrst_s1;
        end
    end

    reg  [ADDR_WIDTH:0] wbin, wptr, rbin, rptr;
    reg  [ADDR_WIDTH:0] wq1_rptr, wq2_rptr, rq1_wptr, rq2_wptr;

    wire [ADDR_WIDTH-1:0] waddr = wbin[ADDR_WIDTH-1:0];
    wire [ADDR_WIDTH-1:0] raddr = rbin[ADDR_WIDTH-1:0];

    wire [ADDR_WIDTH:0] wbin_next = wbin + ((wr_en && !wfull) ? {{ADDR_WIDTH{1'b0}}, 1'b1} : {(ADDR_WIDTH+1){1'b0}});
    wire [ADDR_WIDTH:0] wgray_next = (wbin_next >> 1) ^ wbin_next;
    wire                wfull_val  = (wgray_next == {~wq2_rptr[ADDR_WIDTH:ADDR_WIDTH-1], wq2_rptr[ADDR_WIDTH-2:0]});

    wire [ADDR_WIDTH:0] rbin_next = rbin + ((rd_en && !rempty) ? {{ADDR_WIDTH{1'b0}}, 1'b1} : {(ADDR_WIDTH+1){1'b0}});
    wire [ADDR_WIDTH:0] rgray_next = (rbin_next >> 1) ^ rbin_next;
    wire                rempty_val = (rgray_next == rq2_wptr);

    always @(posedge wclk or negedge wrst_sync_n) begin
        if (!wrst_sync_n) begin
            wq1_rptr <= {(ADDR_WIDTH+1){1'b0}};
            wq2_rptr <= {(ADDR_WIDTH+1){1'b0}};
        end else begin
            wq1_rptr <= rptr;
            wq2_rptr <= wq1_rptr;
        end
    end

    always @(posedge rclk or negedge rrst_sync_n) begin
        if (!rrst_sync_n) begin
            rq1_wptr <= {(ADDR_WIDTH+1){1'b0}};
            rq2_wptr <= {(ADDR_WIDTH+1){1'b0}};
        end else begin
            rq1_wptr <= wptr;
            rq2_wptr <= rq1_wptr;
        end
    end

    always @(posedge wclk or negedge wrst_sync_n) begin
        if (!wrst_sync_n) begin
            wbin <= {(ADDR_WIDTH+1){1'b0}}; wptr <= {(ADDR_WIDTH+1){1'b0}}; wfull <= 1'b0;
        end else begin
            if (wr_en && !wfull) mem[waddr] <= wdata;
            wbin <= wbin_next; wptr <= wgray_next; wfull <= wfull_val;
        end
    end

    always @(posedge rclk or negedge rrst_sync_n) begin
        if (!rrst_sync_n) begin
            rbin <= {(ADDR_WIDTH+1){1'b0}}; rptr <= {(ADDR_WIDTH+1){1'b0}};
            rempty <= 1'b1; rdata <= {DATA_WIDTH{1'b0}};
        end else begin
            if (rd_en && !rempty) rdata <= mem[raddr];
            rbin <= rbin_next; rptr <= rgray_next; rempty <= rempty_val;
        end
    end
endmodule
