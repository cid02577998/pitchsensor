#include <xc.inc>
global pic_setup, clear_screen, glcd_setup, timer1_setup, adc_setup, sampling_setup
extrn glcd_write, glcd_data, glcd_left, glcd_lr
extrn delay_25ms, delay_ms

psect udata_acs

glcd_screen: ds 1
glcd_count: ds 1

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
    call delay_ms
    movlw 0xC0
    movwf BANKMASK(TRISB), A ;GLCD outputs

    clrf BANKMASK(LATD), A
    clrf BANKMASK(TRISD), A ;GLCD data

    bsf BANKMASK(TRISC), 2, A ;signal from LM311
    return


glcd_setup:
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
    call clear_screen
    return

clear_screen:
    clrf glcd_screen, A

clear_page:
    movf glcd_screen, W, A
    addlw 0xB8
    call glcd_write
    movlw 0x40
    call glcd_write
    movlw 64
    movwf glcd_count, A

clear_column:
    movlw 0
    call glcd_data
    decfsz glcd_count, F, A
    bra clear_column
    incf glcd_screen, F, A
    movlw 8
    cpfseq glcd_screen, A
    bra clear_page
    return


timer1_setup:
    movlw 0
    movff WREG, T1GCON
    movlw 0x32
    movwf BANKMASK(T1CON), A
    return


adc_setup:
    bsf TRISA, PORTA_RA0_POSN, A
    banksel ANCON0
    bsf ANSEL0
    movlb 0
    movlw 0x30         
    movwf ADCON1, A
    movlw 0x35         
    movwf ADCON2, A
    movlw 0x01        
    movwf ADCON0, A
    return


sampling_setup:
    movlw 0x12          
    movwf T1CON, A
    movlw 0
    movff WREG, T1GCON  
    banksel CCPTMRS1
    bcf C4TSEL0
    bcf C4TSEL1      
    movlb 0
    clrf CCPR4H, A
    movlw 250
    movwf CCPR4L, A
    movlw 0x0B         
    movwf CCP4CON, A
    bcf CCP4IF
    return