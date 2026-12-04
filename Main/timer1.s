#include <xc.inc>

global count_rises, rise_count_l, rise_count_h

psect udata_acs

rise_count_l:    ds 1
rise_count_h:    ds 1
windows_left:   ds 1
input_high:     ds 1
stable_count:   ds 1
raw_count_l:    ds 1
raw_count_h:    ds 1
multiply_left:  ds 1

psect timer1_code,class=CODE,reloc=2

count_rises:
    clrf stable_count, A
    clrf raw_count_l, A
    clrf raw_count_h, A
    clrf rise_count_l, A
    clrf rise_count_h, A
    clrf input_high, A

    movlw 20
    movwf windows_left, A

    bcf TMR1ON
    movlw 0x3C
    movwf TMR1H, A
    movlw 0xB0
    movwf TMR1L, A
    bcf TMR1IF
    bsf TMR1ON

count_loop:
    btfsc RC2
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
    btg input_high, 0, A

    btfss input_high, 0, A
    bra check_timer

    incf raw_count_l, F, A
    bnz check_timer
    incf raw_count_h, F, A
    bra check_timer

same_level:
    clrf stable_count, A
    bra check_timer

check_timer:
    btfss TMR1IF
    bra count_loop

    bcf TMR1IF
    movlw 0x3C
    movwf TMR1H, A
    movlw 0xB0
    movwf TMR1L, A

    decfsz windows_left, F, A
    bra count_loop

    bcf TMR1ON
    call count_to_frequency
    return

count_to_frequency:
    movlw 2
    movwf multiply_left, A

multiply_again:
    movf raw_count_l, W, A
    addwf rise_count_l, F, A
    movf raw_count_h, W, A
    addwfc rise_count_h, F, A

    decfsz multiply_left, F, A
    bra multiply_again
    return
