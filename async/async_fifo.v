`timescale 1ns/1ps
`default_nettype none

module async_fifo#(
parameter DEPTH=16,
parameter WIDTH=8)(
input wire wr_clk,rd_clk,
input wire wr_rst,rd_rst,
input wire [WIDTH-1:0]wr_data,
input wire wr_en,rd_en,


output wire [WIDTH-1:0]rd_data,
output reg full , empty
); 
localparam AW = $clog2(DEPTH);
reg  [WIDTH-1:0]mem[0:DEPTH-1];
reg  [AW:0]wr_bin,wr_gray,rd_gray;

wire [AW:0]wr_bin_next,wr_gray_next;
wire wr_ok,rd_ok;
reg  [AW:0] rq_1 ,rq_2;
 assign wr_ok = (wr_en&~full);
 assign rd_ok = (rd_en&~empty);


 assign wr_bin_next = wr_bin + wr_ok;
 assign wr_gray_next = wr_bin_next ^(wr_bin_next >>1);
always @(posedge wr_clk )begin  
    if(wr_rst)begin 
        rq_1 <= 0;
        rq_2 <= 0;

    end
    else begin 
        rq_1 <= rd_gray;
        rq_2 <= rq_1;
    end
end


always @(posedge wr_clk)begin 
   
 if(wr_rst)begin
    wr_bin <= 0;
    wr_gray <= 0;
    full <=0;
    end
 else begin
     full <=(wr_gray_next=={~rq_2[AW:AW-1],rq_2[AW-2:0]});
    if (wr_ok) begin
        
        wr_bin <= wr_bin_next;
        wr_gray <= wr_gray_next;
    end
 end
end
 reg [AW:0]wq_1 ,wq_2;
 reg [AW:0]rd_bin;
 wire [AW:0] rd_bin_next,rd_gray_next;
 assign rd_bin_next=rd_bin+rd_ok;
 assign rd_gray_next= rd_bin_next^(rd_bin_next>>1);
 always @(posedge rd_clk)begin 
    if(rd_rst)begin 
        wq_1 <= 0;
        wq_2 <= 0;
    end
    else begin 
        wq_1 <= wr_gray;
        wq_2 <= wq_1;
    end
 end
 always @(posedge rd_clk) begin
    if(rd_rst)begin     
        empty <=1;
        rd_bin <=0;
        rd_gray <=0;
    end
    else begin
        empty <= (rd_gray_next==wq_2);
        if(rd_ok)begin
           rd_bin <= rd_bin_next;
           rd_gray <= rd_gray_next ;

        end
    
    end

 end
 always @(posedge wr_clk) begin
    if (wr_ok) begin
       mem[wr_bin[AW-1:0]] <= wr_data;   
    end
  
 end
assign rd_data =  mem[rd_bin[AW-1:0]];
    
    
  

 
endmodule