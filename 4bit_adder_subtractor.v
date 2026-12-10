// 4-bit adder-subtractor using 2-input NAND gates only.
// SUB=0: A+B.  SUB=1: A-B.

module xor2_nand (
    input  wire a,
    input  wire b,
    output wire y,
    output wire n_ab
);
    wire n_a_nab;
    wire n_b_nab;

    // Four-NAND implementation of XOR.
    // n_ab is exposed so the carry network can share this intermediate.
    nand g1 (n_ab,     a,       b);
    nand g2 (n_a_nab,  a,       n_ab);
    nand g3 (n_b_nab,  b,       n_ab);
    nand g4 (y,        n_a_nab, n_b_nab);
endmodule

module adder_subtractor_4bit (
    input  wire [3:0] A,
    input  wire [3:0] B,
    input  wire       SUB,
    output wire [3:0] RESULT,
    output wire       COUT,
    output wire       BORROW
);
    wire [3:1] bx;
    wire [3:1] p;
    wire [3:1] n_g;
    wire [3:1] n_pc;
    wire [4:1] carry;

    wire n_b0;
    wire n_sub_b0;
    wire n_sc;
    wire n_cout_pre;
    wire n_borrow_pre;
    wire n_ab0;

    // Bit 0 is simplified because the initial carry-in equals SUB:
    // RESULT[0] = A[0] XOR B[0]
    // carry[1]  = A[0]*B[0] + SUB*~B[0]
    xor2_nand u_sum0 (
        .a(A[0]), .b(B[0]), .y(RESULT[0]), .n_ab(n_ab0)
    );
    nand g_b0_inv (n_b0, B[0], B[0]);
    nand g_sub_b0 (n_sub_b0, SUB, n_b0);
    nand g_carry1 (carry[1], n_ab0, n_sub_b0);

    // Bits 1 through 3 use B[i] XOR SUB and a ripple-carry full adder.
    // The first NAND term of each XOR is shared with the carry equation.

    // Bit 1
    xor2_nand u_bx1 (
        .a(B[1]), .b(SUB), .y(bx[1]), .n_ab()
    );
    xor2_nand u_p1 (
        .a(A[1]), .b(bx[1]), .y(p[1]), .n_ab(n_g[1])
    );
    xor2_nand u_sum1 (
        .a(p[1]), .b(carry[1]), .y(RESULT[1]), .n_ab(n_pc[1])
    );
    nand g_carry2 (carry[2], n_g[1], n_pc[1]);

    // Bit 2
    xor2_nand u_bx2 (
        .a(B[2]), .b(SUB), .y(bx[2]), .n_ab()
    );
    xor2_nand u_p2 (
        .a(A[2]), .b(bx[2]), .y(p[2]), .n_ab(n_g[2])
    );
    xor2_nand u_sum2 (
        .a(p[2]), .b(carry[2]), .y(RESULT[2]), .n_ab(n_pc[2])
    );
    nand g_carry3 (carry[3], n_g[2], n_pc[2]);

    // Bit 3
    xor2_nand u_bx3 (
        .a(B[3]), .b(SUB), .y(bx[3]), .n_ab()
    );
    xor2_nand u_p3 (
        .a(A[3]), .b(bx[3]), .y(p[3]), .n_ab(n_g[3])
    );
    xor2_nand u_sum3 (
        .a(p[3]), .b(carry[3]), .y(RESULT[3]), .n_ab(n_pc[3])
    );
    nand g_carry4 (carry[4], n_g[3], n_pc[3]);

    // Two mutually exclusive status outputs, optimised to five NAND gates:
    // COUT   = ~SUB * carry[4]
    // BORROW =  SUB * ~carry[4]
    nand g_status1 (n_sc, SUB, carry[4]);
    nand g_status2 (n_cout_pre, carry[4], n_sc);
    nand g_status3 (n_borrow_pre, SUB, n_sc);
    nand g_status4 (COUT, n_cout_pre, n_cout_pre);
    nand g_status5 (BORROW, n_borrow_pre, n_borrow_pre);
endmodule
