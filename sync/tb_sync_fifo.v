`timescale 1ns/1ps
`default_nettype none
module tb;
localparam WIDTH =8;
parameter DEPTH =16;
 reg             clk=0;
 reg             rst;      
 reg             wr_en;
 reg [WIDTH-1:0] wr_data=0;
 reg             rd_en;
 wire[WIDTH-1:0] rd_data;
 wire            full;
 wire         empty;
 integer seed =1 ;
 initial begin
    if($value$plusargs("seed=%d",seed))
        $display("seed=%0d" ,seed);end

sync_fifo #(.WIDTH(WIDTH),.DEPTH(DEPTH)) u0(.clk(clk),.rst(rst),.wr_en(wr_en),.wr_data(wr_data),.rd_en(rd_en),.rd_data(rd_data),.full(full),.empty(empty));
always #5 clk =~clk;

reg [WIDTH-1:0] exp_q[0:1023];
integer tail=0,head=0;
integer  n_wr=0 ,err=0 ,n_rd=0;
integer  cov_wr_full=0, cov_rd_empty=0,cov_rw_full=0,cov_rw_empty=0 ,cov_rw_mid=0 ,cnt;
always@(posedge clk)begin
    if(!rst)begin 
        cnt = tail -head ;
        if (wr_en & full)                  cov_wr_full  = cov_wr_full  + 1;
        if (rd_en & empty)                 cov_rd_empty = cov_rd_empty + 1;
        if (wr_en & rd_en & full)          cov_rw_full  = cov_rw_full  + 1;
        if (wr_en & rd_en & empty)         cov_rw_empty = cov_rw_empty + 1;
        if (wr_en & rd_en & ~full & ~empty) cov_rw_mid  = cov_rw_mid   + 1;
        if((cnt!==DEPTH)&wr_en)begin
            exp_q[tail]=wr_data;
            tail =tail+1;
            n_wr =n_wr+1;end
           
        if(rd_en&(cnt !== 0))begin 
            if(exp_q[head]!==rd_data)begin 
                err=err+1;
                
            $display("fail t=%0t exp=%0h rd_data=%0h",$time ,exp_q[head],rd_data);end
           
            head=head+1;
            n_rd=n_rd+1;            
           
            end
        
        
        
       
        
        end

end

reg  exp_full,exp_empty ;
integer  not_match=0,match=0;
always@(negedge clk)begin 
exp_full  = (tail - head == DEPTH);
exp_empty = (tail - head == 0);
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




integer i;
initial begin 
$dumpfile("wave.vcd");
$dumpvars(0,tb);
rst=1;
wr_en=0;
rd_en=0;
repeat(2)@(negedge clk);
rst=0;
repeat(2)@(negedge clk);
for(i=0;i<DEPTH;i=i+1)begin 
do_cycle(1,0,i);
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
repeat (200)
do_cycle(({$random(seed)}%4)!=0,{$random(seed)}%4==0,$random(seed));
repeat(200)
do_cycle($random(seed),$random(seed),$random(seed));
repeat(200)
do_cycle({$random(seed)}%4 ==0,{$random(seed)}%4!=0,$random(seed));
while (!empty)
do_cycle(0,1,0);


$display("err =%0d  not_match = %0d n_wr =%0d n_rd=%0d   cov_wr_full=%0d cov_rd_empty=%0d  cov_rw_full=%0d  cov_rw_empty=%0d  cov_rw_mid=%0d ",
err,not_match,n_wr,n_rd, cov_wr_full,cov_rd_empty, cov_rw_full, cov_rw_empty,cov_rw_mid);
if (err === 0&&not_match === 0&& n_rd===n_wr&&cov_wr_full!==0&&cov_rd_empty !==0&&cov_rw_full!==0 && cov_rw_empty!==0 && cov_rw_mid!==0  )    
   $display("TEST PASSED");
else
   $display("TEST FAILED");                                         
$finish;                                    
                                           
                                        

end










endmodule





