`default_nettype none

module arty_a7_top (
    input  wire clk100,
    input  wire reset_n,
    input  wire [3:0] sw,
    input  wire [3:0] btn,
    output wire [3:0] led,
    output wire audio_out
);
    //sw0-sw3 = c4, d4, e4, f4
    //btn0-3 = g4, a4, b4, c5
    wire [7:0] keys = 8'b00000001;

    chiptune_fpga #(
        .CLK_HZ(100_000_000),
        .VIB_UPDATE_HZ(100_000)
    ) piano (
            .clk(clk100),
        .rst_n(reset_n),
        .keys(keys),
        .audio_out(audio_out)
    );

    // led0: lower 4 note active
    // led1: upper 4 active
    // led2: audio signal
    // led3: any key active
    assign led[0] = |keys[3:0];
    assign led[1] = |keys[7:4];
    assign led[2] = audio_out;
    assign led[3] = |keys;

endmodule
`default_nettype wire