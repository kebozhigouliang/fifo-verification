

 # 异步bug植入
## A : full 那行不对rq_2的最高两位取反，写成full <= (wr_gray _next==rq_2)
- 预期 ：这样首先在最开始空时就判定是满的 覆盖率cov_wr_full会一直涨 ，同时因为没有写入，空时读cov_rd_empty 也会一直报错 ，n_rd , n_wr一直为0 
- 实际结果：原 tb：PASS，n_wr=0；加了 fail_full 后 FAIL，fail_full=619
- 结论 ： 原 tb 缺活性检查
-  按原本的tb是不会报错的，因为我们只检查了工作时是否出错，但是如果bug导致DUT本身就没在工作(没有活性)，我们就检测不出来
- 改进 ： 在计分板处增加        `if(full && tail-head <DEPTH-4)'full_fail =full_fail +1;` 
    用DEPTH -4做判据空间 的原因是 ，DUT本身保守延时性，余量=rq_1接收rd_gray 改变后最多10ns +  + rq_2接收 10ns + full在寄存器里被判断出来也要10ns +tb同沿采样1拍也要10ns，这40ns里最多再读两个（包括0ns读的一共三个）DEPTH-3，再多留一个以防万一DEPTH-4 

## B : empty 判定用当前指针empty <= (rd_gray == wq_2) 
- 预期 ：空时那一拍仍然读 ，rd_err会加一报错TEST FAIL,之后因为只要读了 ，`head = head +1` ,致使判断条件 `tail -head =-1`,极可能导致后面读出到都是不存在的数据，因此not_match因为连锁反应不断增加。其他报错也会因为tail-head改变可能存在增加
- 实际结果：seed=5：FAIL，第一条 rd_err 在 4480ns，rd_err=2，not_match=72，n_rd=178 > n_wr=145，fail_full=2
- 结论：根源是 rd_err，其余都是连锁反应；看第一条报错
## C: 同步器只打一拍 ，full/empty都用rq_1/wr_1判断
- 预期：不会有太大变化，仿真中没有亚稳态,仿真仍然会pass，而且用的仍然是旧指针，仿真仍是保守的。
- 实际结果：PASS，数字和干净版本完全一样（122/179/56）
- 结论：仿真抓不到，要靠 CDC 工具
- 但是在实际中真实芯片rq_1可能是亚稳态，没时间稳定就会拿去算full

## D ： 过河不用格雷码用二进制
-  预期：因为使用二进制，仿真任然是pass，因为仿真里没有走线延迟。但实际电路中有可能因为四位都在变化同时因为走线延迟，采到每位随机采到新值或旧值导致最后拿到一个完全意想不到的值，造成严重的错误
- 实际结果没跑，理论分析
- 结论 ：仿真抓不到要靠CDC工具

# tb自身的问题
- 缺少#(.DEPTH(DEPTH),.WIDTH(WIDTH))回环测试时只有默认的DEPTH=16才能通过，没有传递到DUT
- 读一边时$random而不是$random(seed)，随着种子改变，读的激励却不改变
- 原tb只有安全性检查 ， bugA`full <= (wr_gray_next==rq_2)`，检测不出来，即DUT没有活性检测不出来
 增加fail_full来检测