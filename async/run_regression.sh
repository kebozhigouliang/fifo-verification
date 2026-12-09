 pass=0;total=0
for depth in 8 16 32 ; do
    rm -f sim.vvp
    if ! iverilog -P tb.DEPTH=$depth -o sim.vvp async_fifo.v tb_async_fifo.v;then
         total=$((total + 5))
         echo "DEPTH= $depth:COMPILE FAIL"
         continue
    fi
        for seed in 1 2 3 4 5; do
            total=$((total +1))
            if vvp sim.vvp +seed=$seed | grep -q "TEST PASSED"; then
                pass=$((pass + 1))
                echo "DEPTH=$depth seed=$seed : PASS"
            else
                echo "DEPTH=$depth seed=$seed : FAIL"
            fi
    done
done

echo "==================="
echo "PASSED $pass / $total"