`timescale 1ns/1ps

module tb_adder_subtractor_4bit;
    reg  [3:0] A;
    reg  [3:0] B;
    reg        SUB;
    wire [3:0] RESULT;
    wire       COUT;
    wire       BORROW;

    reg  [4:0] expected_sum;
    reg  [3:0] expected_result;
    reg        expected_cout;
    reg        expected_borrow;

    integer ai;
    integer bi;
    integer si;
    integer tests;
    integer errors;

    adder_subtractor_4bit dut (
        .A(A),
        .B(B),
        .SUB(SUB),
        .RESULT(RESULT),
        .COUT(COUT),
        .BORROW(BORROW)
    );

    initial begin
        $dumpfile("adder_subtractor.vcd");
        $dumpvars(0, tb_adder_subtractor_4bit);

        tests = 0;
        errors = 0;
        A = 4'b0000;
        B = 4'b0000;
        SUB = 1'b0;

        // 2 modes * 16 A values * 16 B values = 512 combinations.
        for (si = 0; si < 2; si = si + 1) begin
            for (ai = 0; ai < 16; ai = ai + 1) begin
                for (bi = 0; bi < 16; bi = bi + 1) begin
                    SUB = si;
                    A = ai;
                    B = bi;
                    #1;

                    if (SUB == 1'b0) begin
                        expected_sum = {1'b0, A} + {1'b0, B};
                        expected_result = expected_sum[3:0];
                        expected_cout = expected_sum[4];
                        expected_borrow = 1'b0;
                    end else begin
                        expected_result = A - B;
                        expected_cout = 1'b0;
                        expected_borrow = (A < B);
                    end

                    tests = tests + 1;
                    if ({COUT, BORROW, RESULT} !==
                        {expected_cout, expected_borrow, expected_result}) begin
                        errors = errors + 1;
                        $display("ERROR: SUB=%b A=%h B=%h | got COUT=%b BORROW=%b RESULT=%h | expected COUT=%b BORROW=%b RESULT=%h",
                                 SUB, A, B, COUT, BORROW, RESULT,
                                 expected_cout, expected_borrow, expected_result);
                    end
                end
            end
        end

        $display("----------------------------------------");
        $display("Total combinations checked : %0d", tests);
        $display("Total mismatches           : %0d", errors);
        if (errors == 0)
            $display("PASS: all 512 combinations verified.");
        else
            $display("FAIL: one or more combinations failed.");
        $display("----------------------------------------");
        $finish;
    end
endmodule
