#include <xc.inc>

global pic_setup, GLCD_Setup, timer1_setup
extrn GLCD_delay_ms, GLCD_Both
extrn GLCD_Send_Byte_I, GLCD_Clear

psect setup,class=CODE,reloc=2

pic_setup:
    clrf BANKMASK(INTCON), A
    clrf BANKMASK(OSCTUNE), A
    movlw 0x00
    movwf BANKMASK(OSCCON), A

clock_wait:
    btfss BANKMASK(OSCCON), 3, A
    bra clock_wait

    movlw 3
    call GLCD_delay_ms

    movlw 0xC0
    movwf BANKMASK(TRISB), A
    clrf BANKMASK(LATD), A
    clrf BANKMASK(TRISD), A
    bsf BANKMASK(TRISC), 2, A
    return


GLCD_Setup:
    bsf BANKMASK(LATB), 0, A
    bsf BANKMASK(LATB), 1, A
    bcf BANKMASK(LATB), 2, A
    bcf BANKMASK(LATB), 3, A
    bcf BANKMASK(LATB), 4, A
    bcf BANKMASK(LATB), 5, A

    movlw 25
    call GLCD_delay_ms
    bsf BANKMASK(LATB), 5, A
    movlw 25
    call GLCD_delay_ms

    call GLCD_Both
    movlw 0x3F
    call GLCD_Send_Byte_I
    movlw 0xC0
    call GLCD_Send_Byte_I
    call GLCD_Clear
    return


timer1_setup:
    movlw 0
    movff WREG, T1GCON
    movlw 0x32
    movwf BANKMASK(T1CON), A
    return
