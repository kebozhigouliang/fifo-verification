// Code your testbench here
// or browse Examples
`timescale 1ns/1ps
`default_nettype none
class fifo_op;
  	rand bit w;
  	rand bit r;
  rand bit [7:0] data;
  
  function void show();
    $display("w=%0d r=%0d data=%h",w,r,data);
  endfunction
endclass

module tb;
 
 
localparam WIDTH =8;
parameter DEPTH =16;
 logic             clk=0;
 logic             rst;      
 logic             wr_en;
 logic [WIDTH-1:0] wr_data=0;
 logic             rd_en;
 logic[WIDTH-1:0] rd_data;
 logic            full;
 logic         empty;
 int seed =1 ;
 initial begin
    if($value$plusargs("seed=%d",seed))
        $display("seed=%0d" ,seed);end

sync_fifo #(.WIDTH(WIDTH),.DEPTH(DEPTH)) u0(.clk(clk),.rst(rst),.wr_en(wr_en),.wr_data(wr_data),.rd_en(rd_en),.rd_data(rd_data),.full(full),.empty(empty));
always #5 clk =~clk;

logic [WIDTH-1:0] exp_q[$];
logic [WIDTH-1:0] exp;
int  n_wr=0 ,err=0 ,n_rd=0;
int  cnt;
covergroup cg_fifo;
    cp_op: coverpoint{wr_en,rd_en}{
      bins idle ={2'b00};
      bins rd = {2'b01};
      bins wr = {2'b10};
      bins rw = {2'b11};
    }
    cp_lvl: coverpoint cnt {
      bins full ={DEPTH};
      bins almost_full = {DEPTH-1};
      bins mid = {[2:DEPTH-2]};
      bins one = {1};
      bins empty = {0};
    }
    cx_op_lvl: cross cp_op, cp_lvl;
    endgroup
    cg_fifo cg;
always@(posedge clk)begin
    if(!rst)begin 
        cnt = exp_q.size() ;
       
        cg.sample();
        if((cnt!==DEPTH)&wr_en)begin
            exp_q.push_back(wr_data);
            n_wr =n_wr+1;end
           
        if(rd_en&(cnt !== 0))begin 
            exp=exp_q.pop_front();
            if(exp!==rd_data)begin 
                err=err+1;
            $display("fail t=%0t exp=%0h rd_data=%0h",$time ,exp,rd_data);end
            n_rd=n_rd+1;            
           
            end
        
        
        
       
        
        end

end

logic exp_full,exp_empty ;
int  not_match=0,match=0;
always@(negedge clk)begin 
exp_full  = (exp_q.size() == DEPTH);
exp_empty = (exp_q.size() == 0);
if(!rst)begin
    if (full !== exp_full || empty !== exp_empty) begin 
        not_match= not_match+1;
        $display(" fail t=%0t exp_full =%0h exp_empty=%0h full=%0h empty=%0h",$time,exp_full,exp_empty,full,empty);
    end
    else
        match =match+1;    
 end
end
task  do_cycle(input w,input r,input[WIDTH-1:0]d);begin
 wr_en=w;
 rd_en=r;
 wr_data=d;
 @(negedge clk);end



 endtask        




int i;
 fifo_op op;

initial begin 

cg = new();
$dumpfile("wave.vcd");
$dumpvars(0,tb);
op = new();
rst=1;
wr_en=0;
rd_en=0;
repeat(2)@(negedge clk);
rst=0;
repeat(2)@(negedge clk);
for(i=0;i<DEPTH;i=i+1)begin 
do_cycle(1,0,8'(i));
end
do_cycle(1,0,8'hEE);
repeat(DEPTH)
do_cycle(0,1,0);
do_cycle(0,1,0);
do_cycle(1,0,8'h1E);
do_cycle(0,1,0);
do_cycle(1,1,8'hB2);
do_cycle(1,0,8'hF2);
do_cycle(1,0,8'hE3);
do_cycle(1,1,8'hC5);
do_cycle(1,1,8'h7F);
for (i=0;i<DEPTH-3;i=i+1)begin
do_cycle(1,0,8'hA0+i);end
do_cycle(1,1,8'hF9);
while (!empty) 
do_cycle(0,1,0);
  repeat (200) begin
    if(!op.randomize() with {w dist{1:=3,0:=1};
                             r dist{1:=1,0:=3};      })
      $display("randomize failed");
    do_cycle(op.w , op.r, op.data);end   
  repeat(200)begin
  if(!op.randomize())
    $display("randomize failed");
    do_cycle(op.w , op.r ,op.data);end
  repeat(200)begin
    if(!op.randomize() with {w dist{1:=1,0:=3};
                           r dist {1:=3,0:=1};       })
      $display("randomize failed");
    do_cycle(op.w,op.r,op.data);end
while (!empty)
do_cycle(0,1,0);

$display("cp_op coverage =%0.2f%% cp_lvl coverage = %0.2f%% cx_op_lvl =%0.2f%%",cg.cp_op.get_coverage(),cg.cp_lvl.get_coverage(),cg.cx_op_lvl.get_coverage());
$display("total coverage = %0.2f%%",cg.get_coverage());
if (err === 0&&not_match === 0&& n_rd===n_wr&&cg.get_coverage()==100)
   $display("TEST PASSED");
else
   $display("TEST FAILED");                                         
$finish;                                    
                                           
                                        

end
property p_no_full_and_empty;
  @(posedge clk) disable iff(rst)
  !(full && empty);
endproperty
  a_no_full_and_empty: assert property (p_no_full_and_empty)
    else $error("full and empty both high"); 
property    p_no_full_if_rd;
  @(posedge clk) disable iff(rst)
  (full&& rd_en && !wr_en) |=> !full;
endproperty
    a_no_full_if_rd: assert property (p_no_full_if_rd)
     else $error("full is high after rd"); 
   property p_no_empty_if_wr;
     @(posedge clk) disable iff(rst)
  (empty && wr_en &&!rd_en) |=> !empty;
endproperty
      a_no_empty_if_wr: assert property (p_no_empty_if_wr)
        else $error("empty is high after wr");   

endmodule