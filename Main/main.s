#include <xc.inc>

extrn pic_setup, GLCD_Setup, timer1_setup
extrn count_rises, find_note, GLCD_Display_Results
extrn ADC_Setup, ADC_Capture_512
extrn UART_Setup, UART_Send_ADC_Frame, UART_Receive_FFT_Frequency

psect udata_acs
Main_count_frames: ds 1
Main_display_frames: ds 1

psect main_code,abs
rst:
    org 0x0000
    goto start

start:
    call pic_setup ;Set up the PIC pins and clock
    call GLCD_Setup ;Initialise the display
    call timer1_setup ;Prepare Timer1 for rise counting
    call ADC_Setup ;Set up the analogue input
    call UART_Setup ;Set up communication with Python
    clrf Main_count_frames, A
    clrf Main_display_frames, A

main_loop:
    movf Main_count_frames, F, A
    bnz Main_Skip_Rise_Count ;Keep the previous rise count between updates
    call count_rises ;Count stable rising edges
    call find_note ;Find the note from the lookup table

Main_Skip_Rise_Count:
    call ADC_Capture_512 ;Collect 512 ADC samples
    call UART_Send_ADC_Frame ;Send samples to Python
    call UART_Receive_FFT_Frequency ;Read the FFT result

    incf Main_count_frames, F, A
    movlw 16 ;Update the rise count every 16 frames
    cpfseq Main_count_frames, A
    bra Main_Check_Display
    clrf Main_count_frames, A

Main_Check_Display:
    incf Main_display_frames, F, A
    movlw 3 ;Refresh the GLCD every 3 frames
    cpfseq Main_display_frames, A
    bra Main_Loop_Again
    clrf Main_display_frames, A
    call GLCD_Display_Results

Main_Loop_Again:
    goto main_loop ;Repeat the measurement

    end rst
