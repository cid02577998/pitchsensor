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

psect timer1_code,class=CODE,reloc=2

count_rises:
    clrf stable_count, A
    clrf raw_count_l, A ;Clear the 16-bit edge counter
    clrf raw_count_h, A
    clrf input_high, A ;Start with the stored level low

    movlw 20 ;20 windows of nominal 25 ms at 64 MHz
    movwf windows_left, A

    bcf TMR1ON
    movlw 0x3C ;Load Timer1 with 0x3CB0
    movwf TMR1H, A
    movlw 0xB0
    movwf TMR1L, A
    bcf TMR1IF
    bsf TMR1ON

count_loop:
    btfsc RC2 ;Read the comparator output
    bra sample_high
    bra sample_low

sample_high: ;Compare high input with the stored level
    movf input_high, F, A
    bnz same_level
    bra different_level

sample_low: ;Compare low input with the stored level
    movf input_high, F, A
    bz same_level

different_level:
    incf stable_count, F, A ;Count consecutive changed readings
    movlw 10 ;Require 10 consecutive readings
    cpfseq stable_count, A
    bra check_timer

    clrf stable_count, A
    btg input_high, 0, A ;Accept the new input level

    btfss input_high, 0, A ;Only count rising edges
    bra check_timer

    incf raw_count_l, F, A ;Increment the low byte
    bnz check_timer
    incf raw_count_h, F, A ;Increment high byte on overflow
    bra check_timer

same_level: ;Reset the stability counter
    clrf stable_count, A
    bra check_timer

check_timer:
    btfss TMR1IF ;Check if the timing window has ended
    bra count_loop

    bcf TMR1IF
    movlw 0x3C
    movwf TMR1H, A
    movlw 0xB0
    movwf TMR1L, A

    decfsz windows_left, F, A ;Repeat until all 20 windows are complete
    bra count_loop

    bcf TMR1ON
    call count_to_frequency ;Convert edge count to Hz
    return

count_to_frequency: ;Scale the half-second count to Hz
    movf raw_count_l, W, A
    addwf raw_count_l, W, A ;Double the low byte
    movwf rise_count_l, A
    movf raw_count_h, W, A
    addwfc raw_count_h, W, A ;Double the high byte with Carry
    movwf rise_count_h, A
    return
