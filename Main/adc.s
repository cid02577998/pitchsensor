#include <xc.inc>

global ADC_Setup, ADC_Read, ADC_Capture_512, ADC_samples

psect udata_bank4
ADC_samples:       ds 256 ;First 256 samples

psect udata_bank5
ADC_samples_1:     ds 256 ;Second 256 samples

psect udata_acs
ADC_counter:       ds 1
ADC_blocks_left:   ds 1
ADC_sample:        ds 1

psect adc_code,class=CODE,reloc=2

ADC_Setup:
    bsf TRISA, PORTA_RA0_POSN, A ;Set RA0 as input
    banksel ANCON0
    bsf ANSEL0 ; Enable analogue input AN0
    movlw 0x01
    movwf ADCON0, A ;Select AN0 and enable ADC
    movlw 0x30
    movwf ADCON1, A ;Set ADC references and trigger options
    movlw 0xF6
    movwf ADCON2, A ;Set ADC timing and result format
    movlb 0
    return

ADC_Read:
    bsf GO ;Start the ADC conversion
ADC_Wait_Conversion:
    btfsc GO ; Wait until conversion finishes
    bra ADC_Wait_Conversion
    return

ADC_Capture_512: ; Capture two blocks of 256 samples
    lfsr 0, ADC_samples
    clrf ADC_counter, A ;Counter wraps after 256 samples
    movlw 2
    movwf ADC_blocks_left, A

ADC_Start_Timer3:
    bcf TMR3ON
    clrf T3GCON, A
    movlw 0x32
    movwf T3CON, A
    movlw 0xFF
    movwf TMR3H, A
    movlw 0x06
    movwf TMR3L, A ;Preload for 8 kHz sampling
    bcf TMR3IF
    bsf TMR3ON

ADC_Wait_Timer3:
    btfss TMR3IF ;Wait for the next sampling interval
    bra ADC_Wait_Timer3

    bcf TMR3ON
    movlw 0xFF
    movwf TMR3H, A
    movlw 0x06
    movwf TMR3L, A
    bcf TMR3IF
    bsf TMR3ON

    call ADC_Read ;Take one ADC sample

    swapf ADRESH, W, A ;Extract bits from the ADC high byte
    andlw 0xF0
    movwf ADC_sample, A
    swapf ADRESL, W, A ;Extract bits from the ADC low byte
    andlw 0x0F
    iorwf ADC_sample, F, A ;Combine the upper 8 bits of the ADC result
    movlw 128
    subwf ADC_sample, W, A ;Centre the value around zero
    movwf POSTINC0, A ;Store sample and move to next address

    decfsz ADC_counter, F, A
    bra ADC_Wait_Timer3
    decfsz ADC_blocks_left, F, A ;Check if another block is needed
    bra ADC_Wait_Timer3

ADC_Capture_Done: ;Stop the timer after capturing the samples
    bcf TMR3ON
    return
