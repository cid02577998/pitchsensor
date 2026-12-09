#include <xc.inc>

global pic_setup, GLCD_Setup, timer1_setup
extrn GLCD_delay_ms, GLCD_Both
extrn GLCD_Send_Byte_I, GLCD_Clear

psect setup,class=CODE,reloc=2

pic_setup:
    clrf INTCON, A ;Disable interrupts
    clrf OSCTUNE, A ;Clear oscillator tuning
    movlw 0x00
    movwf OSCCON, A ;Select the primary clock

clock_wait:
    btfss OSCCON, 3, A ;Wait for the primary oscillator
    bra clock_wait

    movlw 3
    call GLCD_delay_ms

    movlw 0xC0
    movwf TRISB, A ;RB0 to RB5 are outputs
    clrf LATD, A
    clrf TRISD, A ;PORTD is the GLCD data bus
    bsf TRISC, 2, A ;RC2 is the comparator input
    return


GLCD_Setup:
    bsf LATB, 0, A ;Deselect the left GLCD controller
    bsf LATB, 1, A ;Deselect the right GLCD controller
    bcf LATB, 2, A ;Select instruction mode
    bcf LATB, 3, A ;Set write mode
    bcf LATB, 4, A ;Keep Enable low
    bcf LATB, 5, A ;Hold GLCD in reset

    movlw 25
    call GLCD_delay_ms
    bsf LATB, 5, A ;Release GLCD reset
    movlw 25
    call GLCD_delay_ms

    call GLCD_Both ;Select both GLCD controllers
    movlw 0x3F ;Turn on the display
    call GLCD_Send_Byte_I
    movlw 0xC0 ;Set the start line to zero
    call GLCD_Send_Byte_I
    call GLCD_Clear ;Clear the screen
    return


timer1_setup:
    movlw 0
    movff WREG, T1GCON ;Disable Timer1 gate control
    movlw 0x32 ;Internal clock, 1:8 prescaler, 16-bit mode
    movwf T1CON, A
    return
