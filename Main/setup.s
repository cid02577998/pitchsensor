#include <xc.inc>
global picsetup, clearscreen, glcdsetup, clearcolumn, timer1_setup
extrn glcd_write, get_get_glcd_data, glcd_left, glcd_lr, delay_25ms

psect pic,class=CODE,reloc=2
picsetup:
    clrf BANKMASK(INTCON), A
    movlw 0x72
    movwf BANKMASK(OSCCON), A ; 16 MHz internal clock

    clrf BANKMASK(LATB), A
    movlw 0xC0
    movwf BANKMASK(TRISB), A ;GLCD outputs

    clrf BANKMASK(LATD), A
    clrf BANKMASK(TRISD), A ;GLCD data

    bsf BANKMASK(TRISC), 2, A ;signal from LM311
    return

psect udata_acs
glcd_screen: DS 1
glcd_count: DS 1
delay_count: DS 1
long_count: DS 1

psect glcd,class=CODE,reloc=2
glcdsetup:
    bsf BANKMASK(LATB),0,A
    bsf BANKMASK(LATB),1,A
    bcf BANKMASK(LATB),2,A
    bcf BANKMASK(LATB),3,A
    bcf BANKMASK(LATB),4,A
    bcf BANKMASK(LATB),5,A
    call delay_25ms
    bsf BANKMASK(LATB),5,A
    call delay_25ms

    call glcd_lr
    movlw 0x3F ; turn display on
    call glcd_write
    movlw 0xC0 ; start from line 0
    call glcd_write

    clrf glcd_screen, A ; clear all pages
clearscreen:
    movf glcd_screen, W, A
    addlw 0xB8
    call glcd_write
    movlw 0x40
    call glcd_write
    movlw 64
    movwf glcd_count, A
clearcolumn:
    movlw 0
    call get_glcd_data
    decfsz glcd_count, F, A
    bra clearcolumn
    incf glcd_screen, F, A
    movlw 8
    cpfseq glcd_screen, A
    bra clearscreen
    return

psect timer,class=CODE,reloc=2
timer1_setup:
    movlw 0
    movff WREG, T1GCON
    movlw 0x32
    movwf BANKMASK(T1CON), A
    return