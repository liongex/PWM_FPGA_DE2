
#include <stdint.h>
#include "system.h"
#include "io.h"
#include "unistd.h"
#include "sys/alt_stdio.h"

#define PWM_REG_PERIOD   0x00
#define PWM_REG_DUTY     0x04
#define PWM_REG_CTRL     0x08
#define PWM_REG_COUNTER  0x0C

#define SYS_CLK_HZ       50000000UL

static void pwm_set(uint32_t freq_hz, uint8_t duty_percent) {
    if (freq_hz == 0) return;
    if (duty_percent > 100) duty_percent = 100;

    uint32_t period_cycles = SYS_CLK_HZ / freq_hz;
    uint32_t duty_cycles   = (uint32_t)(((uint64_t)period_cycles * duty_percent) / 100ULL);

    IOWR_32DIRECT(AVALON_PWM_0_BASE, PWM_REG_PERIOD, period_cycles);
    IOWR_32DIRECT(AVALON_PWM_0_BASE, PWM_REG_DUTY,   duty_cycles);
}

static void pwm_enable(uint8_t enable) {
    IOWR_32DIRECT(AVALON_PWM_0_BASE, PWM_REG_CTRL, (enable ? 1U : 0U));
}

int main(void) {
    uint8_t duty = 0;
    int8_t  step = 5;

    alt_putstr("PWM ativo no endereco 0x5000\n");

    pwm_set(1000, 0); // Frequencia de 1 kHz (50.000 ciclos @ 50 MHz)
    pwm_enable(1);

    while (1) {
        pwm_set(1000, duty);
        usleep(50000); // 50 ms por passo

        if (duty >= 100) {
            step = -5;
        } else if (duty == 0) {
            step = 5;
        }
        duty += step;
    }

    return 0;
}
