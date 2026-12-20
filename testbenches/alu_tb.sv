module alu_tb;
    reg [31:0] a, b;
    reg [3:0] op;
    wire [31:0] result;
    alu uut(.a(a), .b(b), .alu_ctrl(op), .result(result));

    task automatic check(input [3:0] code, input [31:0] x, y, expected);
        begin
            op = code; a = x; b = y; #1;
            if (result !== expected)
                $fatal(1, "op %d: got %h, expected %h", code, result, expected);
        end
    endtask

    initial begin
        check(0, 15, 10, 25);
        check(1, 15, 10, 5);
        check(2, 1, 33, 2); // shift amount uses bits 4:0
        check(3, -1, 1, 1); // signed comparison
        check(3, 10, 5, 0);
        check(4, -1, 1, 0); // unsigned comparison
        check(5, 15, 3, 12);
        check(6, -1, 1, 'h7fffffff);
        check(7, -4, 1, -2);
        check(8, 'hff00, 'hf0f0, 'hfff0);
        check(9, 'hff00, 'hf0f0, 'hf000);
        $finish;
    end
endmodule
