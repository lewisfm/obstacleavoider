typedef logic [8*32-1:0] testname_t;
integer test_num = 0;
testname_t test_name = "idle";  // 32 chars
task automatic start_test(input testname_t name);
    test_name = name;
    test_num += 1;
    $display("[%0t] TEST %0d: --- %0s ---", $time, test_num, name);
endtask
