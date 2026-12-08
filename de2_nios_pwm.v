module de2_nios_pwm (
    input  wire       CLOCK_50,
    input  wire [0:0] KEY,
    output wire [0:0] LEDG,
    output wire [0:0] GPIO_0
);

    wire pwm_sig;

    nios_system u0 (
        .clk_clk        (CLOCK_50),
        .reset_reset_n  (KEY[0]),
        .pwm_out_export (pwm_sig)
    );

    assign LEDG[0]   = pwm_sig;
    assign GPIO_0[0] = pwm_sig;

endmodule