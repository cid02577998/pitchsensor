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
    call pic_setup
    call GLCD_Setup
    call timer1_setup
    call ADC_Setup
    call UART_Setup
    clrf Main_count_frames, A
    clrf Main_display_frames, A

main_loop:
    movf Main_count_frames, F, A
    bnz Main_Skip_Rise_Count
    call count_rises
    call find_note

Main_Skip_Rise_Count:
    call ADC_Capture_512
    call UART_Send_ADC_Frame
    call UART_Receive_FFT_Frequency
    incf Main_count_frames, F, A
    movlw 16
    cpfseq Main_count_frames, A
    bra Main_Check_Display
    clrf Main_count_frames, A

Main_Check_Display:
    incf Main_display_frames, F, A
    movlw 3
    cpfseq Main_display_frames, A
    bra Main_Loop_Again
    clrf Main_display_frames, A
    call GLCD_Display_Results

Main_Loop_Again:
    goto main_loop

    end rst
