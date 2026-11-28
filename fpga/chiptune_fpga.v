`default_nettype none

module chiptune_fpga #(
    parameter integer CLK_HZ = 100_000_000,
    parameter integer VIB_UPDATE_HZ = 100_000
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] keys,
    output wire       audio_out
);
    reg [7:0] keys_meta;
    reg [7:0] keys_sync;

    always @(posedge clk) begin
        if (!rst_n) begin
            keys_meta <= 8'b0;
            keys_sync <= 8'b0;
        end else begin
            keys_meta <= keys;
            keys_sync <= keys_meta;
        end
    end

    wire any_key_active = |keys_sync;
    function [17:0] note_reload;
        input integer note;
        begin
            case (note)
                0: note_reload = (CLK_HZ / (2 * 262)) - 1; //c4
                1: note_reload = (CLK_HZ / (2 * 294)) - 1; //d4
                2: note_reload = (CLK_HZ / (2 * 330)) - 1; //e4
                3: note_reload = (CLK_HZ / (2 * 349)) - 1; //f4
                4: note_reload = (CLK_HZ / (2 * 392)) - 1; //g4
                5: note_reload = (CLK_HZ / (2 * 440)) - 1; //a4
                6: note_reload = (CLK_HZ / (2 * 494)) - 1; //b4
                7: note_reload = (CLK_HZ / (2 * 523)) - 1; //c5
                default: note_reload = (CLK_HZ / (2 * 262)) - 1;
            endcase
        end
    endfunction
    localparam integer VIB_DIV = CLK_HZ / VIB_UPDATE_HZ;
    
    reg [31:0] vib_div;
    reg [15:0] vib_phase;

    always @(posedge clk) begin
        if (!rst_n || !any_key_active) begin
            vib_div   <= 0;
            vib_phase <= 0;
        end else if (vib_div == VIB_DIV - 1) begin
            vib_div   <= 0;
            vib_phase <= vib_phase + 1'b1;
        end else begin
            vib_div <= vib_div + 1'b1;
        end
    end
    reg [17:0] note_counter [0:7];
    reg [7:0] tone;

    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : note_gen

            localparam [17:0] BASE_RELOAD = note_reload(i);
            localparam [17:0] VIB_DEPTH =
                (BASE_RELOAD + 1) / 200;

            wire [17:0] reload_value;

            assign reload_value =
                (vib_phase[15:14] == 2'b01)
                    ? BASE_RELOAD + VIB_DEPTH :
                (vib_phase[15:14] == 2'b11)
                    ? BASE_RELOAD - VIB_DEPTH :
                      BASE_RELOAD;

            always @(posedge clk) begin
                if (!rst_n) begin
                    note_counter[i] <= 0;
                    tone[i] <= 0;
                end else if (!keys_sync[i]) begin
                    note_counter[i] <= 0;
                    tone[i] <= 0;
                end else if (note_counter[i] == 0) begin
                    note_counter[i] <= reload_value;
                    tone[i] <= ~tone[i];
                end else begin
                    note_counter[i] <= note_counter[i] - 1'b1;
                end
            end
        end
    endgenerate
    assign audio_out = |tone;
endmodule
`default_nettype wire