#include <xc.inc>

global UART_Setup, UART_Transmit_Byte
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
UART_checksum:          ds 1
UART_timeout_windows:   ds 1
UART_rx_low:            ds 1
UART_rx_high:           ds 1

psect uart_code,class=CODE,reloc=2

UART_Setup:
    bsf SPEN                 ; Enable serial port
    bcf SYNC                 ; Asynchronous mode
    bsf BRGH                 ; High-speed BRG
    bsf BRG16                ; 16-bit BRG
    bcf TX9                  ; 8-bit data
    bsf TXEN                 ; Enable transmitter
    clrf SPBRGH1, A
    movlw 7
    movwf SPBRG1, A ; 2 Mbaud at 64 MHz

    bsf TRISC, PORTC_TX1_POSN, A
    bsf TRISC, 7, A ; Set RC7 as RX input
    bsf CREN ; Enable continuous reception
    clrf UART_sequence, A ; Start frame numbering at zero
    clrf HARM_status, A ; Clear the valid FFT flag
    clrf FFT_freq_l, A
    clrf FFT_freq_h, A
    return

UART_Transmit_Byte:
    btfss TX1IF ;Wait for space in TXREG1
    bra UART_Transmit_Byte
    movwf TXREG1, A ;Send the byte
    return
    
UART_Send_ADC_Frame: ;Build and send the ADC packet
    movlw 'G' ;Start the GTUN header
    call UART_Transmit_Byte
    movlw 'T'
    call UART_Transmit_Byte
    movlw 'U'
    call UART_Transmit_Byte
    movlw 'N'
    call UART_Transmit_Byte

    movlw 1 ;Packet version
    call UART_Transmit_Byte
    movf UART_sequence, W, A
    call UART_Transmit_Byte
    incf UART_sequence, F, A ;Increment the frame number

    movlw 0x40 ;Sample rate low byte (8000 Hz)
    call UART_Transmit_Byte
    movlw 0x1F ;Sample rate high byte
    call UART_Transmit_Byte
    movlw 0x00 ;Sample count low byte
    call UART_Transmit_Byte
    movlw 0x02 ;Sample count high byte (512 samples)
    call UART_Transmit_Byte

    movf rise_count_l, W, A ;Send rise count frequency
    call UART_Transmit_Byte
    movf rise_count_h, W, A
    call UART_Transmit_Byte
    movf note_index, W, A ;Send the note index
    call UART_Transmit_Byte

    clrf UART_checksum, A
    lfsr 2, ADC_samples ;Point FSR2 to the ADC buffer
    movlw 2
    movwf UART_blocks_left, A ;Send two blocks of 256 bytes
UART_Next_Block:
    clrf UART_counter, A
UART_Send_Sample:
    movf POSTINC2, W, A
    xorwf UART_checksum, F, A ;Update the checksum
    call UART_Transmit_Byte
    decfsz UART_counter, F, A
    bra UART_Send_Sample
    decfsz UART_blocks_left, F, A
    bra UART_Next_Block

    movf UART_checksum, W, A ;Send the final checksum
    call UART_Transmit_Byte
    return

UART_Receive_FFT_Frequency: ;Wait for the reply from Python
    clrf HARM_status, A
    clrf FFT_freq_l, A
    clrf FFT_freq_h, A

    ;Start the reply timeout
    movlw 2
    movwf UART_timeout_windows, A ;Allow two timer windows
    bcf TMR1ON
    movlw 0x3C
    movwf TMR1H, A
    movlw 0xB0
    movwf TMR1L, A
    bcf TMR1IF
    bsf TMR1ON

UART_RX_Find_Header:
    call UART_Read_Byte
    bnc UART_RX_Done ;Stop if the read timed out
    xorlw 'F'
    bnz UART_RX_Find_Header

    call UART_Read_Byte
    bnc UART_RX_Done ;Stop if the read timed out
    xorlw 'F'
    bnz UART_RX_Find_Header

    call UART_Read_Byte ;Read and ignore the sequence byte
    bnc UART_RX_Done

    call UART_Read_Byte
    bnc UART_RX_Done
    movwf UART_rx_low, A ;Read the FFT frequency low byte

    call UART_Read_Byte
    bnc UART_RX_Done
    movwf UART_rx_high, A ;Read the FFT frequency high byte

    call UART_Read_Byte ;Read and ignore the checksum byte
    bnc UART_RX_Done

    movf UART_rx_low, W, A
    andwf UART_rx_high, W, A
    xorlw 0xFF
    bz UART_RX_Done ;no valid frequency

    movff UART_rx_low, FFT_freq_l ;Save the received frequency
    movff UART_rx_high, FFT_freq_h
    movlw 1
    movwf HARM_status, A ;Mark the FFT result as valid

UART_RX_Done: ;Stop the timeout timer
    bcf TMR1ON
    return

UART_Read_Byte: ;Wait for one received byte
UART_Byte_Poll:
    btfsc OERR
    bra UART_Byte_Reset_Receiver

    btfsc RC1IF ;Check if a byte has arrived
    bra UART_Byte_Ready

    btfss TMR1IF ;Check if the timer has overflowed
    bra UART_Byte_Poll

    bcf TMR1IF
    movlw 0x3C
    movwf TMR1H, A
    movlw 0xB0
    movwf TMR1L, A
    decfsz UART_timeout_windows, F, A ;Wait until both windows have passed
    bra UART_Byte_Poll
    bcf STATUS, 0, A ;Clear Carry if no byte arrived
    return

UART_Byte_Reset_Receiver: ;Reset the receiver after an overrun
    bcf CREN
    bsf CREN
    bra UART_Byte_Poll

UART_Byte_Ready:
    movf RCREG1, W, A
    bsf STATUS, 0, A ;Set Carry when a byte is read
    return
