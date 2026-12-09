#!/bin/bash
# 第一行告诉系统：用 bash 来执行这个文件

pass=0          # 通过的次数（shell 里变量赋值，等号两边不能有空格）
total=0         # 总共跑的次数

for depth in 4 16 32; do
  rm -f sim.vvp                    # 外层循环：三种深度
  if !  iverilog -P tb.DEPTH=$depth -o sim.vvp sync_fifo.v tb_sync_fifo.v;then
         total=$((total +3))
        echo "DEPTH= $depth:COMPILE FAIL"
        continue
  fi
    for seed in 1 2 3; do                   # 内层循环：三个种子
        total=$((total + 1))
        if vvp sim.vvp +seed=$seed | grep -q "TEST PASSED"; then
            pass=$((pass + 1))
            echo "DEPTH=$depth seed=$seed : PASS"
        else
            echo "DEPTH=$depth seed=$seed : FAIL"
        fi
    done
done

echo "======================"
echo "PASSED $pass / $total"