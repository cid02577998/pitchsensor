#include <xc.inc>

global pic_setup, GLCD_Setup, timer1_setup
extrn GLCD_delay_ms, GLCD_Both
extrn GLCD_Send_Byte_I, GLCD_Clear

psect setup,class=CODE,reloc=2

pic_setup:
    clrf INTCON, A
    clrf OSCTUNE, A
    movlw 0x00
    movwf OSCCON, A

clock_wait:
    btfss OSCCON, 3, A
    bra clock_wait

    movlw 3
    call GLCD_delay_ms

    movlw 0xC0
    movwf TRISB, A
    clrf LATD, A
    clrf TRISD, A
    bsf TRISC, 2, A
    return


GLCD_Setup:
    bsf LATB, 0, A
    bsf LATB, 1, A
    bcf LATB, 2, A
    bcf LATB, 3, A
    bcf LATB, 4, A
    bcf LATB, 5, A

    movlw 25
    call GLCD_delay_ms
    bsf LATB, 5, A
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
    movwf T1CON, A
    return
