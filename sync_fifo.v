`timescale 1ns/1ps
`default_nettype none

module sync_fifo #(
    parameter WIDTH = 8,
    parameter DEPTH = 16   // must be a power of 2
)(
    input  wire             clk,
    input  wire             rst,      
    input  wire             wr_en,
    input  wire [WIDTH-1:0] wr_data,
    input  wire             rd_en,
    output wire [WIDTH-1:0] rd_data,
    output wire            full,
    output wire           empty
);
 localparam AW = $clog2(DEPTH);
 reg [AW:0]count;
  wire wr_ok,rd_ok;
 reg [WIDTH-1:0] mem [0:DEPTH-1];
 reg [AW-1:0] wr_ptr ,rd_ptr;
 assign wr_ok =(wr_en&~full);
 assign rd_ok =(rd_en&~empty);

 always@(posedge clk) begin
    if(rst)begin 
        wr_ptr<=0;
        
       
    end
    else if(wr_ok)begin
        mem[wr_ptr]<=wr_data;
        wr_ptr <=wr_ptr+1;end
    
  end
 always @(posedge clk)begin 
    if (rst) begin
        count<=0;
    end
    else if(rd_ok&~wr_ok)
        count <=count-1;
    
   
  
    else if(wr_ok&~rd_ok)
        count <=count+1; 
 end
 assign full =(count==DEPTH);
 assign empty =(count==0);
 always @(posedge clk)begin 
    if(rst)
        rd_ptr<=0;
    else if(rd_ok)begin 
        rd_ptr<=rd_ptr+1;
    end
    
 end
assign rd_data=mem[rd_ptr];
endmodule
