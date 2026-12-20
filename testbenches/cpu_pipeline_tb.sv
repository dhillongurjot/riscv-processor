module cpu_pipeline_tb;
    reg clk = 0, reset = 1;
    integer i, stalls = 0;
    reg [31:0] saved_pc, saved_instr;
    cpu_pipeline #(.IMAGE("")) uut(.clk(clk), .reset(reset));
    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/cpu_pipeline.vcd");
        $dumpvars(0, cpu_pipeline_tb);
        for (i = 0; i < 32; i = i + 1)
            uut.imem[i] = 32'h00000013; // nop
        uut.imem[0] = 32'h00a00093; // addi x1, x0, 10
        uut.imem[1] = 32'h01400113; // addi x2, x0, 20
        uut.imem[2] = 32'h002081b3; // add  x3, x1, x2
        uut.imem[3] = 32'h00302023; // sw   x3, 0(x0)
        uut.imem[4] = 32'h00002203; // lw   x4, 0(x0)
        uut.imem[5] = 32'h00120293; // addi x5, x4, 1
        uut.imem[6] = 32'hfff00313; // addi x6, x0, -1
        uut.imem[7] = 32'h00000013; // nop
        uut.imem[8] = 32'h00128393; // addi x7, x5, 1 (WB to ID)
        @(negedge clk);
        reset = 0;
        repeat (15) begin
            @(posedge clk);
            if (uut.load_use_hazard) begin
                stalls = stalls + 1;
                saved_pc = uut.pc;
                saved_instr = uut.IFID_instr;
                #1;
                if (uut.pc !== saved_pc || uut.IFID_instr !== saved_instr ||
                    uut.IDEX_reg_write !== 0 || uut.IDEX_mem_write !== 0)
                    $fatal(1, "Load-use stall failed");
            end
        end
        if (stalls != 1 || uut.regfile.regs[1] !== 10 ||
            uut.regfile.regs[2] !== 20 || uut.regfile.regs[3] !== 30 ||
            uut.regfile.regs[4] !== 30 || uut.regfile.regs[5] !== 31 ||
            uut.regfile.regs[6] !== -1 || uut.regfile.regs[7] !== 32)
            $fatal(1, "Unexpected stalls or register values");
        $display("stalls=%0d x3=%0d x4=%0d x5=%0d", stalls,
                 uut.regfile.regs[3], uut.regfile.regs[4], uut.regfile.regs[5]);
        $finish;
    end
endmodule
