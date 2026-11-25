#include <xc.inc>

global ADC_Setup, ADC_Read

psect adc_code, class=CODE

ADC_Setup:
    bsf TRISA, PORTA_RA0_POSN, A
    banksel ANCON0
    bsf ANSEL0

    movlw 0x01
    movwf ADCON0, A

    movlw 0x30
    movwf ADCON1, A

    movlw 0xF6
    movwf ADCON2, A

    movlb 0
    return

ADC_Read:
    bsf GO

adc_loop:
    btfsc GO
    bra adc_loop
    return


