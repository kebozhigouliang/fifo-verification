`timescale 1ns/1ps
`default_nettype none

module tb;
parameter DEPTH=16;
localparam WIDTH=8;

 reg wr_clk=0,rd_clk=0;
 reg wr_rst,rd_rst;
 reg [WIDTH-1:0]wr_data;
 reg wr_en,rd_en;
 wire[WIDTH-1:0]rd_data;
 wire full , empty;

 async_fifo  #(.WIDTH(WIDTH),.DEPTH(DEPTH)) U0 (.wr_clk(wr_clk),.rd_clk(rd_clk),.wr_rst(wr_rst)
 ,.rd_rst(rd_rst),.wr_data(wr_data)
 ,.wr_en(wr_en),.rd_en(rd_en),.rd_data(rd_data),.full(full)
 ,.empty(empty));

always #5 wr_clk=~wr_clk ;
always #8.5 rd_clk = ~rd_clk ;

task  wr_cycle(input b , input [WIDTH-1:0] k); begin
    wr_en = b;
    wr_data = k;
    @(negedge wr_clk);

end

endtask

task  rd_cycle(input c );begin
    rd_en = c;
    @(negedge rd_clk);
end
endtask
integer i ,  fail_cnt;
integer seed = 1;
reg wr_done=0,rd_done=0;
initial begin
    if($value$plusargs("seed=%d",seed))
        $display("seed = %0d ",seed);
    else
        $display("seed = %0d(default)",seed);

    $dumpfile("wave.vcd");
    $dumpvars(0,tb);
    wr_rst = 1;
    wr_en = 0;
  repeat(2)@(negedge wr_clk);
    wr_rst = 0 ;
  repeat(2)@(negedge wr_clk);
   for (i = 0 ;i<300 ; i = i+1 ) begin
    wr_cycle({$random(seed)}%4<3,$random(seed));
    
   end
    for (i = 0 ; i <300 ; i =i +1 )begin
        wr_cycle({$random(seed)}%4<1,$random(seed));
    end
     wr_cycle(0,0);
     wr_done = 1 ;
   

wait(wr_done && rd_done);
$display("not_match=%0d , wr_err=%0d ,rd_err=%0d,n_wr=%0d,n_rd=%0d,cov_wr_full = %0d ,cov_rd_empty = %0d ,fail_full = %0d"
,not_match,wr_err,rd_err,n_wr,n_rd,cov_wr_full,cov_rd_empty,fail_full);
if(not_match === 0&&wr_err===0 &&rd_err === 0&&cov_rd_empty+n_rd===rd_try
&&cov_wr_full +n_wr=== wr_try&&n_wr==n_rd&&cov_wr_full>0&&cov_rd_empty>0&&fail_full===0)
$display("TEST PASSED");
else
$display("TEST FAILED");

$finish;

        
end

initial begin
    rd_rst = 1;
    rd_en = 0;
    repeat(2)@(negedge rd_clk);
      rd_rst = 0 ;
    repeat(2)@(negedge rd_clk);
     repeat(176)
     rd_cycle({$random(seed)}%4<1);
     repeat(176)
     rd_cycle({$random(seed)}%4<3);
     wait(wr_done)
     repeat(10)
    rd_cycle(0);
    while (!empty)
     rd_cycle(1);
     rd_done = 1 ;
    
end


reg [WIDTH-1:0] exp_w [0:1023];
integer tail = 0 ,head = 0,wr_err = 0,rd_err= 0,not_match= 0
,n_wr=0,n_rd=0,cov_rd_empty=0,cov_wr_full=0 , wr_try = 0,rd_try = 0,fail_full=0 ;
always @(posedge wr_clk) begin
   if(!wr_rst)begin
   if(full && tail-head <DEPTH-4) fail_full = fail_full+1;
   if(wr_en) wr_try = wr_try+1;    
   if(full && wr_en) cov_wr_full = cov_wr_full+1;end
   if (!wr_rst && wr_en && ~full)begin
   
    if (tail-head == DEPTH) begin
        $display("fail t=%0t full=%0d ",$time , full);
        wr_err = wr_err+1;
    end 
    
     n_wr = n_wr+1;     
        
    
     exp_w [tail] = wr_data;
     tail = tail +1 ;
   end
    
end

always @(posedge rd_clk) begin
    if(!rd_rst)begin
    if(rd_en) rd_try = rd_try+1;
    if(empty && rd_en) cov_rd_empty = cov_rd_empty +1;end
    if(!rd_rst && rd_en && ~empty)begin
        
        if (tail-head == 0) begin
            $display("fail t=%0t empty=%0d",$time, empty);
            rd_err = rd_err +1;
        end
        else if (rd_data!==exp_w[head]) begin
            not_match = not_match +1 ;
            $display("DATA FAIL t=%0t exp=%h got=%h"
            ,$time ,exp_w[head],rd_data);
        end
        
            n_rd =n_rd+1;
            head =head+1;
    end
end




 endmodule
