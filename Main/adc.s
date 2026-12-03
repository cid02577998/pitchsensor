#include <xc.inc>

global ADC_Setup, ADC_Read, ADC_Capture_128, ADC_Capture_512, ADC_Capture_1024, ADC_samples

psect udata_bank4
ADC_samples:       ds 256

psect udata_bank5
ADC_samples_1:     ds 256

psect udata_bank6
ADC_samples_2:     ds 256

psect udata_bank7
ADC_samples_3:     ds 256

psect udata_acs
ADC_counter:       ds 1
ADC_blocks_left:   ds 1
ADC_sample:        ds 1

psect adc_code,class=CODE,reloc=2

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
ADC_Wait_Conversion:
    btfsc GO
    bra ADC_Wait_Conversion
    return

ADC_Capture_128:
    lfsr 0, ADC_samples
    movlw 128
    movwf ADC_counter, A
    clrf ADC_blocks_left, A
    bra ADC_Start_Timer3

ADC_Capture_512:
    lfsr 0, ADC_samples
    clrf ADC_counter, A
    movlw 2
    movwf ADC_blocks_left, A
    bra ADC_Start_Timer3

ADC_Capture_1024:
    lfsr 0, ADC_samples
    clrf ADC_counter, A
    movlw 4
    movwf ADC_blocks_left, A

ADC_Start_Timer3:
    bcf BANKMASK(T3CON), 0, A
    clrf BANKMASK(T3GCON), A
    movlw 0x32
    movwf BANKMASK(T3CON), A
    movlw 0xFF
    movwf BANKMASK(TMR3H), A
    movlw 0x06
    movwf BANKMASK(TMR3L), A
    bcf BANKMASK(PIR2), 1, A
    bsf BANKMASK(T3CON), 0, A

ADC_Wait_Timer3:
    btfss BANKMASK(PIR2), 1, A
    bra ADC_Wait_Timer3

    bcf BANKMASK(T3CON), 0, A
    movlw 0xFF
    movwf BANKMASK(TMR3H), A
    movlw 0x06
    movwf BANKMASK(TMR3L), A
    bcf BANKMASK(PIR2), 1, A
    bsf BANKMASK(T3CON), 0, A

    call ADC_Read

    swapf BANKMASK(ADRESH), W, A
    andlw 0xF0
    movwf ADC_sample, A
    swapf BANKMASK(ADRESL), W, A
    andlw 0x0F
    iorwf ADC_sample, F, A
    movlw 128
    subwf ADC_sample, W, A
    movwf POSTINC0, A

    decfsz ADC_counter, F, A
    bra ADC_Wait_Timer3
    movf ADC_blocks_left, F, A
    bz ADC_Capture_Done
    decfsz ADC_blocks_left, F, A
    bra ADC_Wait_Timer3

ADC_Capture_Done:
    bcf BANKMASK(T3CON), 0, A
    return
