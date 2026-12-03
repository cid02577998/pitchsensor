#include <xc.inc>

global UART_Setup, UART_Transmit_Message, UART_Transmit_Byte
global UART_Send_ADC_Frame, UART_Receive_FFT_Frequency
global FFT_freq_l, FFT_freq_h, HARM_status
extrn ADC_samples, rise_count_l, rise_count_h, note_index

psect udata_acs
 
FFT_freq_l:		ds 1
FFT_freq_h:		ds 1
HARM_status:		ds 1
UART_counter:           ds 1
UART_blocks_left:       ds 1
UART_sequence:          ds 1
UART_last_sequence:     ds 1
UART_checksum:          ds 1
UART_timeout_windows:   ds 1
UART_rx_sequence:       ds 1
UART_rx_low:            ds 1
UART_rx_high:           ds 1
UART_rx_checksum:       ds 1

psect uart_code,class=CODE,reloc=2

UART_Setup:
    bsf SPEN
    bcf SYNC
    bsf BRGH
    bcf TX9
    bsf TXEN 
    bsf BRG16
    movlw 7
    movwf SPBRG1, A
    bsf TRISC, PORTC_TX1_POSN, A
    
    bsf BANKMASK(TRISC), 7, A
    bsf BANKMASK(RCSTA1), 4, A
    clrf UART_sequence, A
    clrf HARM_status, A
    clrf FFT_freq_l, A
    clrf FFT_freq_h, A
    return

UART_Transmit_Message:
    movwf UART_counter, A
UART_Loop_message:
    movf POSTINC2, W, A
    call UART_Transmit_Byte
    decfsz UART_counter, F, A
    bra UART_Loop_message
    return

UART_Transmit_Byte:
    btfss TX1IF
    bra UART_Transmit_Byte
    movwf TXREG1, A
    return

UART_Send_ADC_Frame:
    movlw 'G'
    call UART_Transmit_Byte
    movlw 'T'
    call UART_Transmit_Byte
    movlw 'U'
    call UART_Transmit_Byte
    movlw 'N'
    call UART_Transmit_Byte

    movlw 1
    call UART_Transmit_Byte
    movff UART_sequence, UART_last_sequence
    movf UART_sequence, W, A
    call UART_Transmit_Byte
    incf UART_sequence, F, A

    movlw 0x40
    call UART_Transmit_Byte
    movlw 0x1F
    call UART_Transmit_Byte
    movlw 0x00
    call UART_Transmit_Byte
    movlw 0x02
    call UART_Transmit_Byte

    movf rise_count_l, W, A
    call UART_Transmit_Byte
    movf rise_count_h, W, A
    call UART_Transmit_Byte
    movf note_index, W, A
    call UART_Transmit_Byte

    clrf UART_checksum, A
    lfsr 2, ADC_samples
    movlw 2
    movwf UART_blocks_left, A
UART_Next_Block:
    clrf UART_counter, A
UART_Send_Sample:
    movf POSTINC2, W, A
    xorwf UART_checksum, F, A
    call UART_Transmit_Byte
    decfsz UART_counter, F, A
    bra UART_Send_Sample
    decfsz UART_blocks_left, F, A
    bra UART_Next_Block

    movf UART_checksum, W, A
    call UART_Transmit_Byte
    return

UART_Receive_FFT_Frequency:
    clrf HARM_status, A
    clrf FFT_freq_l, A
    clrf FFT_freq_h, A

    btfss BANKMASK(RCSTA1), 1, A
    bra UART_RX_Start_Timer
    bcf BANKMASK(RCSTA1), 4, A
    bsf BANKMASK(RCSTA1), 4, A

UART_RX_Start_Timer:
    movlw 2
    movwf UART_timeout_windows, A
    bcf BANKMASK(T1CON), 0, A
    movlw 0x3C
    movwf BANKMASK(TMR1H), A
    movlw 0xB0
    movwf BANKMASK(TMR1L), A
    bcf BANKMASK(PIR1), 0, A
    bsf BANKMASK(T1CON), 0, A

UART_RX_Find_Header:
    call UART_Read_Byte
    bnc UART_RX_Done
    xorlw 'F'
    bnz UART_RX_Find_Header

    call UART_Read_Byte
    bnc UART_RX_Done
    xorlw 'F'
    bnz UART_RX_Find_Header

    call UART_Read_Byte
    bnc UART_RX_Done
    movwf UART_rx_sequence, A

    call UART_Read_Byte
    bnc UART_RX_Done
    movwf UART_rx_low, A

    call UART_Read_Byte
    bnc UART_RX_Done
    movwf UART_rx_high, A

    call UART_Read_Byte
    bnc UART_RX_Done
    movwf UART_rx_checksum, A

    movf UART_last_sequence, W, A
    cpfseq UART_rx_sequence, A
    bra UART_RX_Find_Header

    movf UART_rx_sequence, W, A
    xorwf UART_rx_low, W, A
    xorwf UART_rx_high, W, A
    xorlw 0xA5
    xorwf UART_rx_checksum, W, A
    bnz UART_RX_Find_Header

    movf UART_rx_low, W, A
    andwf UART_rx_high, W, A
    xorlw 0xFF
    bz UART_RX_Done

    movff UART_rx_low, FFT_freq_l
    movff UART_rx_high, FFT_freq_h
    movlw 1
    movwf HARM_status, A

UART_RX_Done:
    bcf BANKMASK(T1CON), 0, A
    return

UART_Read_Byte:
UART_Byte_Poll:
    btfsc BANKMASK(RCSTA1), 1, A
    bra UART_Byte_Reset_Receiver

    btfsc BANKMASK(PIR1), 5, A
    bra UART_Byte_Ready

    btfss BANKMASK(PIR1), 0, A
    bra UART_Byte_Poll

    bcf BANKMASK(PIR1), 0, A
    movlw 0x3C
    movwf BANKMASK(TMR1H), A
    movlw 0xB0
    movwf BANKMASK(TMR1L), A
    decfsz UART_timeout_windows, F, A
    bra UART_Byte_Poll
    bcf BANKMASK(STATUS), 0, A
    return

UART_Byte_Reset_Receiver:
    bcf BANKMASK(RCSTA1), 4, A
    bsf BANKMASK(RCSTA1), 4, A
    bra UART_Byte_Poll

UART_Byte_Ready:
    btfsc BANKMASK(RCSTA1), 2, A
    bra UART_Byte_Discard
    movf BANKMASK(RCREG1), W, A
    bsf BANKMASK(STATUS), 0, A
    return
UART_Byte_Discard:
    movf BANKMASK(RCREG1), W, A
    bra UART_Byte_Poll
