`default_nettype none

module tt_um_dooshpro_chiptune_fpga (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    reg [8:0] clk_div;

    wire tick_en = (clk_div == 9'd499);

    always @(posedge clk) begin
        if (!rst_n)
            clk_div <= 0;
        else if (tick_en)
            clk_div <= 0;
        else
            clk_div <= clk_div + 1'b1;
    end
    reg [7:0] keysync1;
    reg [7:0] keysync2;

    always @(posedge clk) begin
        if (!rst_n) begin
            keysync1 <= 8'b0;
            keysync2 <= 8'b0;
        end else begin
            keysync1 <= ui_in;
            keysync2 <= keysync1;
        end
    end

    wire any_key_active = |keysync2;

    localparam [7:0] reloadC4 = 190;
    localparam [7:0] reloadD4 = 169;
    localparam [7:0] reloadE4 = 151;
    localparam [7:0] reloadF4 = 142;
    localparam [7:0] reloadG4 = 127;
    localparam [7:0] reloadA4 = 113;
    localparam [7:0] reloadB4 = 100;
    localparam [7:0] reloadC5 = 95;

    reg [7:0] cnt [0:7];
    reg [7:0] tone;
    reg [15:0] vibcnt;

    always @(posedge clk) begin
        if (!rst_n || !any_key_active)
            vibcnt <= 0;
        else if (tick_en)
            vibcnt <= vibcnt + 1'b1;
    end
    function [7:0] getnote;
        input integer key;
        begin
            case (key)
                0: getnote = reloadC4;
                1: getnote = reloadD4;
                2: getnote = reloadE4;
                3: getnote = reloadF4;
                4: getnote = reloadG4;
                5: getnote = reloadA4;
                6: getnote = reloadB4;
                7: getnote = reloadC5;
                default: getnote = reloadC4;
            endcase
        end
    endfunction
    genvar i;

    generate
        for (i = 0; i < 8; i = i + 1) begin : notes

            wire [7:0] reloadval;

            assign reloadval =
                (vibcnt[15:14] == 2'b01)
                    ? getnote(i) + 1'b1 :
                (vibcnt[15:14] == 2'b11)
                    ? getnote(i) - 1'b1 :
                      getnote(i);

            always @(posedge clk) begin

                if (!rst_n) begin
                    cnt[i] <= 0;
                    tone[i] <= 0;
                end

                else if (!keysync2[i]) begin
                    cnt[i] <= 0;
                    tone[i] <= 0;
                end

                else if (tick_en) begin

                    if (cnt[i] == 0) begin
                        cnt[i] <= reloadval;
                        tone[i] <= ~tone[i];
                    end

                    else begin
                        cnt[i] <= cnt[i] - 1'b1;
                    end

                end
            end
        end
    endgenerate
    wire audio = |tone;

    assign uo_out = {audio, 7'b0};
    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;

    wire _unused = &{ena, uio_in, 1'b0};
endmodule
`default_nettype wire