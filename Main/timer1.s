    #include <xc.inc>
    global measure_freq, frequency_l, frequency_h

    frequency_l: ds 1
    frequency_h: ds 1
    windows_left: ds 1
    input_high: ds 1

measure_freq:
    clrf frequency_l, A
    clrf frequency_h, A
    clrf input_high, A
    movlw 8
    movwf windows_left, A ;count rise in 1 second

    bcf BANKMASK(T1CON), 0, A
    movlw 0x0B
    movwf BANKMASK(TMR1H), A
    movlw 0xDC
    movwf BANKMASK(TMR1L), A
    bcf BANKMASK(PIR1), 0, A
    bsf BANKMASK(T1CON), 0, A

count_loop:
    btfss BANKMASK(PORTC), 2, A
    bra input_low

    movf input_high, F, A
    bnz check_timer
    movlw 1
    movwf input_high, A
    incf frequency_l, F, A
    bnz check_timer
    incf frequency_h, F, A
    bra check_timer

input_low:
    clrf input_high, A

check_timer:
    btfss BANKMASK(PIR1), 0, A
    bra count_loop
    bcf BANKMASK(PIR1), 0, A
    movlw 0x0B
    movwf BANKMASK(TMR1H), A
    movlw 0xDC
    movwf BANKMASK(TMR1L), A
    decfsz windows_left, F, A
    bra count_loop
    bcf BANKMASK(T1CON), 0, A
    return
