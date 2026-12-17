 # 同步 FIFO 的设计与验证

 ## 简介
 做了一个参数化同步 FIFO 和 自检 testbench 。练习完整的验证流程：规格 → 测试计划 → 自检 tb → 植入 bug → 回归

 ## 设计规格
 - 位宽`WIDTH`(默认为8)、深度`DEPTH`（默认 16，必须是2的幂）
 - 读方式：先行显示(FWFT),`rd_data`是组合输出，始终显示队头数据
 - 满空判断 :用计数器 count来判断（`$clog2(DEPTH)+1`位），`count ==DEPTH`为满，`count == 0` 为空
 - 满时写：忽略写入，即使同一拍在读
 - 空时读：忽略读，即使同一拍在写
 - 复位：复位后 empty=1、full=0

 |  信号  |  方向  |  位宽  |  说明  |
 |---|---|---|---|
 |  clk   |  输入  |   1    | 时钟   |
 |  rst   |  输入  |   1   |  重置   |
 |  wr_en |  输入  |   1   |  写入使能，为1时写入wr_data|
 |  rd_en  | 输入  |   1   |  读出使能,为1是读出一个数据|
 |  wr_data| 输入  | WIDTH-1:0|写入数据|
 | rd_data  | 输出 | WIDTH-1:0|读出数据| 
 | full    | 输出  | 1|为满时，输出1|
 | empty  | 输出   | 1|为空时，输出1|
 
 详细规格见[spec.md](spec.md)

 ## 验证方案
 - tb： 记分板（`exp_q`）：用一个不会绕圈的大数组来模拟FIFO，以及通过`exp_q[tail]`来模拟用以存储写入的地址 ，`exp_q[head]`来对应读出的地址
 - flag 检查：通过检查（`tail -head ==DEPTH`）检查full ，通过检查(`tail -head ==0`)检查empty,每拍在下降沿比较
 - 覆盖率：用于检查（满时写，空时读，空时、满时、中间时同时读写）发生的次数
  
 - 测试内容: 定向测试 :测试了1.满时写2.空时读3.空时读写4.中间读写5.满时读写6.复位后empty7.full的值8.检验了读取顺序，超过16次是否会循环 9 . 还有三段随机测试(均写、偏写、偏读)





 ## 验证结果
 - 回归:3种深度（`DEPTH`=4,16,32） ✖️ 3个种子，全部通过
 - 植入 bug实验：
 
| # | 植入的 bug | 记分板 | flag 检查 |
|---|---|---|---|
| 0 | 满时仍写入（`wr_ok = wr_en`） | ✅ | ✅ |
| 1 | 空时仍读出（`rd_ok = rd_en`） | ✅ | ✅ |
| 2 | 提前一个报满（`full = count == DEPTH-1`） | ✅* | ✅ |
| 3 | 同时读写时 count 只减不加 | ✅ | ✅ |
| 4 | 满时写入覆盖旧数据（写入块用 `wr_en`） | ✅ | ❌ |


详情请见[bug_injection.md](bug_injection.md)


覆盖率（DEPTH=16，seed=5）：

```
err=0 not_match=0 n_wr=199 n_rd=199
cov_wr_full=132 cov_rd_empty=97 cov_rw_full=39 cov_rw_empty=24 cov_rw_mid=62
TEST PASSED
```

## 如何运行
编译单个配置 :
```bash
cd sync
iverilog -P tb.DEPTH=16 -o sim.vvp sync_fifo.v tb_sync_fifo.v
 vvp sim.vvp +seed=1
```            

跑回归：(3种深度✖️3个种子)
```bash
bash run_regression.sh
```

## 遇到的问题和收获
遇到的问题
- 1.用DUT里的full来给计分板决定要不要往数列里记一个数据(`wr_en&~full`),植入bug2时会导致，tb用同样出错full的规格判断是否写入，进而使DUT和tb写入地址和数据都是一致的不会报错。
 - 改进：用计分板自己的数据来判断是否写入，`tail-head` 
- 2.计分板读分支时，又会有一个问题，tail 在有效写时会发生改变（tail+1），没法用这一拍的tail-head ,我们想要的是拿这一拍开始时的tail-head判断是否为满或空
- 改进：用cnt=tail-head放到判断前，这就生成了一个快照，用cnt来判断就不会出错
- 3.随机测试时只用`$random`容易导致出现1,0过于平均，读写各位百分之50，FIFO的数据个数在空的附近游走，500拍一次都没写满，是覆盖率(cov_wr_full没涨)暴露了这个问题
 - 改进 ：将随机测试分为三段，一段为有效写概率更高`do_cycle(({$random}%4)!=0,{$random}%4==0,$random)`
                            第二段为有效读概率更高的
                            第三段读写概率一样高的
- 4.tb里读出时即使 读出数据即使与期望读出数据不同(`exp_q[head]!==rd_data`) head 也要继续向前挪动+1
- 改进 加`head=head+1`放在与有效读同级，只要发生有效读就加1  
- 5.回归脚本误报，编译失败时脚本仍然运行旧的 sim.vvp，导致误报 PASS → 编译前删旧文件、编译失败直接报 COMPILE FAIL


## SystemVerilog 版本

在原来 Verilog tb 的基础上，用 SV 逐步改写，现在有三个版本：

| 文件 | 内容 | 仿真器 |
|---|---|---|
| tb_sync_fifo.v | 原版，Verilog | iverilog |
| tb_sync_fifo_q.sv | 记分板改用队列 | iverilog（加 -g2012） |
| tb_sync_fifo_rand.sv | 类 + 约束随机 + 功能覆盖率+断言 | Synopsys VCS（在 EDA Playground 上运行） |

### 1. 队列记分板
原来用tail -head 来代表数据个数判断空满等 ，现在换为队列后不用手动维护tail-head
### 2. 约束随机激励
用一个类封装每一次读写操作，再用randomize () with 给三段激励各自加上需要的临时比例约束，代替原来的$random算式

### 3. 功能覆盖率
- 两个 coverpoint：操作 op分为只读rd，只写wr，空闲idle,同时读写rw ; 水位level分为，满时full ，空时empty，几乎满时almost_full，几乎空时one，中间mid
- 两者交叉，共 20 种组合
- 其中almost_full、one位于空满交界处，bug最容易出现，因此要特别分一个桶
- 判定标准：功能检查全部通过，并且覆盖率达到 100%

### 4. 对比实验
把偏写的那段激励换成空闲do_cycle(0,0,0)，模拟"激励有缺陷"：

| | 原来的覆盖率计数器 | covergroup |
|---|---|---|
| 结果 |  cov_rw_full=1  cov_wr_full=2,都大于0，->pass | cx_op_lvl=90%  total=96.67% TEST FAILED→ FAIL |

原来的计数器只能检测到是否碰到，关键事件是否发生过，而且只能盯着5种情况;covergroup能把20种组合全部列出来，少一个就能检测到
### 5.断言
三条规则
- 不能空满同时发生
- 满时只读下一拍必须是非满
- 空时只写下一拍必须是非满
植入bug2 把 full条件变为(DEPTH-1),后三条都没有报错，说明full自身条件虽然改变了，但是其与读写的对应关系并没有改变，断言检查的那些关系依然成立。但是记分板里有当拍真正正确的答案与之对比，因此能揪出来。所以两种检查是互补的都要有。
### 运行方法
- tb_sync_fifo_q.sv：`iverilog -g2012 -o sim.vvp sync_fifo.v tb_sync_fifo_q.sv`
- tb_sync_fifo_rand.sv：- tb_sync_fifo_rand.sv 贴到 testbench.sv，sync_fifo.v 贴到 design.sv，仿真器选 Synopsys VCS