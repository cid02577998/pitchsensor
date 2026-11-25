#include <xc.inc>
global count_rises, rise_count_l, rise_count_h

psect udata_acs

rise_count_l: ds 1
rise_count_h: ds 1
windows_left: ds 1
input_high: ds 1
stable_count: ds 1

psect timer1_code,class=CODE,reloc=2

count_rises:
    clrf stable_count, A
    clrf rise_count_l, A
    clrf rise_count_h, A
    clrf input_high, A
    movlw 32
    movwf windows_left, A

    bcf BANKMASK(T1CON), 0, A ;clear tmr1
    movlw 0x0B
    movwf BANKMASK(TMR1H), A
    movlw 0xDC
    movwf BANKMASK(TMR1L), A ;write inital tmr1 values
    bcf BANKMASK(PIR1), 0, A ;clear overflow detection
    bsf BANKMASK(T1CON), 0, A ;start tmr1

count_loop:
    btfsc BANKMASK(PORTC), 2, A ;check logic level on RC2
    bra sample_high
    bra sample_low

sample_high:
    movf input_high, F, A
    bnz same_level
    bra different_level

sample_low:
    movf input_high, F, A
    bz same_level

different_level:
    incf stable_count, F, A
    movlw 10
    cpfseq stable_count, A
    bra check_timer

    clrf stable_count, A
    btg input_high, 0, A ;

    btfss input_high, 0, A
    bra check_timer

    incf rise_count_l, F, A
    bnz check_timer
    incf rise_count_h, F, A
    bra check_timer

same_level:
    clrf stable_count, A
    bra check_timer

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
