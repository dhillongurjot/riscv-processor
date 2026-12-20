module snake_tb;
    reg clk, reset;
    wire hsync, vsync;
    wire [2:0] rgb;

    system uut(
        .clk(clk), .reset(reset),
        .hsync(hsync), .vsync(vsync), .rgb(rgb)
    );

    always #20 clk = ~clk;

    integer i, frame;

    initial begin
        clk = 0; reset = 1; #40;
        reset = 0;

        // wait for init() to finish
        repeat(20000) @(posedge clk);

        // capture 32 snapshots
        for (frame = 0; frame < 32; frame = frame + 1) begin
            // sample independently of the software delay loop
            repeat(12000) @(posedge clk);

            $display("FRAME %0d", frame);
            for (i = 0; i < 512; i = i + 1)
                $display("%0d", uut.fb.tiles[i]);
        end

        $display("DONE");
        $finish;
    end
endmodule