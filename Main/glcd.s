#include <xc.inc>
global glcd_left, glcd_right, glcd_lr, glcd_write, glcd_data
global delay_25ms, delay_ms
psect udata_acs

ms_count:    ds 1
delay_count: ds 1
long_count: ds 1

psect glcd_code,class=CODE,reloc=2

glcd_left:
    bcf BANKMASK(LATB), 0, A
    bsf BANKMASK(LATB), 1, A
    return

glcd_right:
    bsf BANKMASK(LATB), 0, A
    bcf BANKMASK(LATB), 1, A
    return

glcd_lr:
    bcf BANKMASK(LATB), 0, A
    bcf BANKMASK(LATB), 1, A
    return

glcd_write:
    bcf BANKMASK(LATB), 2, A
    bra write_byte

glcd_data:
    bsf BANKMASK(LATB), 2, A

write_byte:
    movwf BANKMASK(LATD), A
    call delay_1us
    bsf BANKMASK(LATB), 4, A
    call delay_1us
    bcf BANKMASK(LATB), 4, A
    call delay_short
    return

delay_short:
    movlw 4
    movwf long_count, A
short_outer:
    movlw 160
    movwf delay_count, A
short_loop:
    nop
    decfsz delay_count, F, A
    bra short_loop
    decfsz long_count, F, A
    bra short_outer
    return
    
delay_25ms:
    movlw 25
    bra delay_ms

delay_ms:
    movwf ms_count, A
ms_loop:
    movlw 16
    movwf long_count, A
delay_loop:
    movlw 249
    movwf delay_count, A
delay_main:
    nop
    decfsz delay_count, F, A
    bra delay_main
    decfsz long_count, F, A
    bra delay_loop
    decfsz ms_count, F, A
    bra ms_loop
    return

delay_1us:
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    return

