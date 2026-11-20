    #include <xc.inc>
    global glcd_left, glcd_right, glcd_lr, glcd_write, get_glcd_data
    psect udata_acs

    delay_count: ds 1
    long_count:  ds 1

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

get_glcd_data:
    bsf BANKMASK(LATB), 2, A

write_byte:
    movwf BANKMASK(LATD), A
    nop
    nop
    nop
    bsf BANKMASK(LATB), 4, A
    nop
    nop
    nop
    bcf BANKMASK(LATB), 4, A
    call delay_short
    return

delay_short:
    movlw 160
    movwf delay_count, A
short_loop:
    nop
    decfsz delay_count, F, A
    bra short_loop
    return
    
delay_25ms:
    movlw 100
    movwf long_count, A
delay_loop:
    movlw 250
    movwf delay_count, A
delay_main:
    nop
    decfsz delay_count, F, A
    bra delay_main
    decfsz long_count, F, A
    bra delay_loop
    return

