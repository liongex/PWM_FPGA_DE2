module avalon_pwm (
    input  wire        clk,
    input  wire        reset_n,

    // Interface Avalon-MM Slave
    input  wire [1:0]  avs_address,
    input  wire        avs_chipselect,
    input  wire        avs_read,
    input  wire        avs_write,
    input  wire [3:0]  avs_byteenable,
    input  wire [31:0] avs_writedata,
    output reg  [31:0] avs_readdata,

    // Interface Conduit (Saída Física)
    output wire        pwm_out
);

    reg [31:0] reg_period;
    reg [31:0] reg_duty;
    reg        reg_enable;
    reg [31:0] counter;

    // Escrita síncrona nos registradores com suporte a chipselect e byteenable
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            reg_period <= 32'd50000; // Padrão: 1 kHz @ 50 MHz
            reg_duty   <= 32'd25000; // Padrão: 50% duty cycle
            reg_enable <= 1'b0;
        end else if (avs_chipselect && avs_write) begin
            case (avs_address)
                2'b00: begin
                    if (avs_byteenable[0]) reg_period[7:0]   <= avs_writedata[7:0];
                    if (avs_byteenable[1]) reg_period[15:8]  <= avs_writedata[15:8];
                    if (avs_byteenable[2]) reg_period[23:16] <= avs_writedata[23:16];
                    if (avs_byteenable[3]) reg_period[31:24] <= avs_writedata[31:24];
                end
                2'b01: begin
                    if (avs_byteenable[0]) reg_duty[7:0]   <= avs_writedata[7:0];
                    if (avs_byteenable[1]) reg_duty[15:8]  <= avs_writedata[15:8];
                    if (avs_byteenable[2]) reg_duty[23:16] <= avs_writedata[23:16];
                    if (avs_byteenable[3]) reg_duty[31:24] <= avs_writedata[31:24];
                end
                2'b10: begin
                    if (avs_byteenable[0]) reg_enable <= avs_writedata[0];
                end
                default: ;
            endcase
        end
    end

    // Leitura combinacional dos registradores
    always @(*) begin
        if (avs_chipselect && avs_read) begin
            case (avs_address)
                2'b00:   avs_readdata = reg_period;
                2'b01:   avs_readdata = reg_duty;
                2'b10:   avs_readdata = {31'd0, reg_enable};
                2'b11:   avs_readdata = counter;
                default: avs_readdata = 32'd0;
            endcase
        end else begin
            avs_readdata = 32'd0;
        end
    end

    // Lógica do Contador e Comparador PWM
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            counter <= 32'd0;
        end else if (reg_enable) begin
            if (counter >= reg_period - 1)
                counter <= 32'd0;
            else
                counter <= counter + 32'd1;
        end else begin
            counter <= 32'd0;
        end
    end

    assign pwm_out = (reg_enable && (counter < reg_duty)) ? 1'b1 : 1'b0;

endmodule