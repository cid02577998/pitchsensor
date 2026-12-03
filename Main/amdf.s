#include <xc.inc>

global samples, count, lag, sample_a, sumL, sumH, prevL, prevH, dip, period, thresholdL, thresholdH, min_sample, max_sample, frequencyL, frequencyH, remL, remH, digit, divisor

sample_rate EQU 8000
compare_count EQU 128
lag_min  EQU 15      
lag_max  EQU 128    
min_span EQU 8        

psect udata_acs
count: ds 1
lag: ds 1
sample_a: ds 1
sumL: ds 1
sumH: ds 1
prevL: ds 1
prevH: ds 1
dip: ds 1    
period: ds 1         
thresholdL: ds 1
thresholdH: ds 1
min_sample: ds 1
max_sample: ds 1
frequencyL: ds 1
frequencyH: ds 1
remL: ds 1
remH: ds 1
digit: ds 1
divisor: ds 1

psect udata_bank4
samples: ds 256 

psect code,abs
rst:
    org 0x0000
    goto start

psect amdf_code,class=CODE

start:
    bcf GIE                
    call adcsetup
    call timer1_setup

main_loop:
    call samplecollect
    call findperiod
    call t_to_freq
    call
    bra main_loop

adcsetup:
    bsf TRISA, PORTA_RA0_POSN, A
    banksel ANCON0
    bsf ANSEL0
    movlw 0x01             
    movwf ADCON0, A
    movlw 0x30             
    movwf ADCON1, A
    movlw 0x36           
    movwf ADCON2, A        
    movlb 0
    return

adcread:
    bsf GO
adctimeout:
    btfsc GO
    bra adctimeout
    return

timer1_setup:
    movlw 00110010b
    movwf T1CON, A
    clrf T1GCON, A
    banksel CCPTMRS1
    clrf BANKMASK(CCPTMRS1), B
    movlb 0
    movlw 00001011b
    movwf CCP4CON, A
    clrf CCPR4H, A
    movlw 250
    movwf CCPR4L, A
    bcf CCP4IF
    return

samplecollect:
    lfsr 0, samples
    clrf count, A         
    bcf TMR1ON
    clrf TMR1H, A        
    clrf TMR1L, A
    bcf CCP4IF
    bsf TMR1ON

sampletimeout:
    btfss CCP4IF
    bra sampletimeout
    bcf CCP4IF
    call adcread
    movff ADRESH, POSTINC0 
    decfsz count, F, A
    bra sampletimeout
    bcf TMR1ON
    return
    
amdfsetup:
    lfsr 0, samples
    clrf count, A
    movlw 0xFF
    movwf min_sample, A
    clrf max_sample, A

spandelay:
    movf POSTINC0, W, A
    movwf sample_a, A
    subwf min_sample, W, A 
    btfsc CARRY
    movff sample_a, min_sample
    movf sample_a, W, A
    subwf max_sample, W, A
    btfss CARRY
    movff sample_a, max_sample
    decfsz count, F, A
    bra spandelay
    movf min_sample, W, A
    subwf max_sample, W, A
    movwf sample_a, A     
    movlw MIN_SPAN
    subwf sample_a, W, A
    btfss CARRY
    return              
    movf sample_a, W, A
    mullw 16
    movff PRODL, thresholdL
    movff PRODH, thresholdH
    bsf CARRY
    return

amdfsum:
    lfsr 0, samples
    lfsr 1, samples
    movf lag, W, A
    addwf FSR1L, F, A
    movlw 0
    movwf sumL, A
    movwf sumH, A
    movlw compare_count
    movwf count, A

diff_loop:
    movf POSTINC0, W, A
    movwf sample_a, A
    movf POSTINC1, W, A  
    subwf sample_a, W, A
    btfss CARRY          
    addwf sumL, F, A
    movlw 0              
    addwfc sumH, F, A
    decfsz count, F, A
    bra diff_loop
    return

findperiod:
    clrf period, A
    call amdfsetup
    btfss CARRY
    return
    clrf dip, A
    movlw lag_min
    movwf lag, A
    call amdfsum
    movff sumL, prevL
    movff sumH, prevH
    incf lag, F, A

summemory:
    movff sumL, prevL
    movff sumH, prevH
    incf lag, F, A
    movlw lag_max+1
    subwf lag, W, A
    btfss ZERO
    bra lag_loop
    return 
dipsum:
    bsf dip, 0, A

lagloop:
    call amdfsum
    movf prevL, W, A
    subwf sumL, W, A
    movf prevH, W, A
    subwfb sumH, W, A   
    bra dipsum
    btfss dip, 0, A
    bra sum_memory
    movf thresholdL, W, A
    subwf prevL, W, A
    movf thresholdH, W, A
    subwfb prevH, W, A   
    btfss CARRY
    decf lag, W, A      
    movwf period, A
    clrf dip, A
    bra sum_memory
t_to_freq:
    clrf frequencyL, A
    clrf frequencyH, A
    movf period, W, A
    btfsc ZERO
    return
    movlw low(sample_rate)
    movwf remL, A
    movlw high(sample_rate)
    movwf remH, A
divide:
    movf period, W, A
    subwf remL, W, A
    movlw 0
    subwfb remH, W, A
    btfss CARRY
    return             
    movf period, W, A
    subwf remL, F, A
    movlw 0
    subwfb remH, F, A
    incf frequencyL, F, A
    btfsc ZERO
    incf frequencyH, F, A
    bra divide


  
uart_Setup:
    bsf SPEN
    bcf SYNC        
    bcf BRGH
    bcf BRG16
    bcf TX9           
    bsf TXEN
    movlw 103    
    movwf SPBRG1, A
    bsf TRISC, PORTC_TX1_POSN, A
    return

uart_byte:            
    btfss TX1IF
    bra uart_byte
    movwf TXREG1, A
    return


uart_Result:
    movf period, W, A
    btfsc ZERO
    bra no_pitch
    movff frequencyL, remL
    movff frequencyH, remH
    movlw 100
    movwf divisor, A
    call uart_digit
    movlw 10
    movwf divisor, A
    call uart_digit
    movf remL, W, A
    addlw 0x30        
    call uart_byte
    bra uart_newline

no_pitch:
    movlw '-'
    call uart_byte
    movlw '-'
    call uart_byte
    movlw '-'
    call uart_byte
    
uart_newline:
    movlw 0x0D
    call uart_byte
    movlw 0x0A
    call uart_byte
    return

uart_digit:
    clrf digit, A
digit_loop:
    movf divisor, W, A
    subwf remL, W, A
    movlw 0
    subwfb remH, W, A
    btfss CARRY
    bra digit_ready
    movf divisor, W, A
    subwf remL, F, A
    movlw 0
    subwfb remH, F, A
    incf digit, F, A
    bra digit_loop
digit_ready:
    movf digit, W, A
    addlw 0x30
    call uart_byte
    return

    end rst
