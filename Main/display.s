#include <xc.inc>

; Show a note and compare the two independent measured frequencies.
; FREQ: Timer1 rise counting on RC2. FFT: estimated fundamental from AN0.
; Message output uses the FSR2 / POSTINC2 loop taught in Lecture 6.
; The GLCD_ names reflect our actual graphical display.

global GLCD_Display_Results
extrn GLCD_Clear, GLCD_Set_Page, GLCD_Send_Byte_D, GLCD_Write_Message
extrn rise_count_l, rise_count_h
extrn note_index
extrn FFT_freq_l, FFT_freq_h, HARM_status

; The message buffer is addressed through FSR2, so it does not
; need to occupy the limited Access RAM.
psect display_message,space=1,class=RAM
GLCD_message:          ds 16

psect udata_acs
GLCD_semitone:         ds 1
GLCD_octave:           ds 1
GLCD_letter:           ds 1
GLCD_sharp:            ds 1
GLCD_number_l:         ds 1
GLCD_number_h:         ds 1
GLCD_divisor_l:        ds 1
GLCD_divisor_h:        ds 1
GLCD_digit:            ds 1
GLCD_digits_started:   ds 1
GLCD_force_digit:      ds 1

psect display_code,class=CODE,reloc=2

GLCD_Display_Results:
    ; A simple display update: clear once, then write four rows.
    call GLCD_Clear

    movlw 0
    call GLCD_Set_Page
    call GLCD_Print_Title

    movlw 2
    call GLCD_Set_Page
    call GLCD_Print_Note_Line

    movlw 4
    call GLCD_Set_Page
    call GLCD_Print_Frequency_Line

    movlw 6
    call GLCD_Set_Page
    call GLCD_Print_FFT_Line
    return


GLCD_Print_Note_Line:
    call GLCD_Print_Note_Label

    movf rise_count_l, W, A
    iorwf rise_count_h, W, A
    bz GLCD_Print_No_Signal

    movf note_index, W, A
    xorlw 0xFF
    bz GLCD_Print_Out_Of_Range

    call GLCD_Print_Note_Name
    return


GLCD_Print_Frequency_Line:
    call GLCD_Print_Frequency_Label

    movff rise_count_l, GLCD_number_l
    movff rise_count_h, GLCD_number_h
    call GLCD_Print_Number

    call GLCD_Print_Hz
    return


GLCD_Print_FFT_Line:
    call GLCD_Print_FFT_Label

    movf HARM_status, F, A
    bnz GLCD_FFT_Available
    goto GLCD_Print_Unknown

GLCD_FFT_Available:
    movff FFT_freq_l, GLCD_number_l
    movff FFT_freq_h, GLCD_number_h
    call GLCD_Print_Number
    call GLCD_Print_Hz
    return

GLCD_Print_Title:
    lfsr 2, GLCD_message
    movlw 'G'
    movwf POSTINC2, A
    movlw 'U'
    movwf POSTINC2, A
    movlw 'I'
    movwf POSTINC2, A
    movlw 'T'
    movwf POSTINC2, A
    movlw 'A'
    movwf POSTINC2, A
    movlw 'R'
    movwf POSTINC2, A
    movlw ' '
    movwf POSTINC2, A
    movlw 'T'
    movwf POSTINC2, A
    movlw 'U'
    movwf POSTINC2, A
    movlw 'N'
    movwf POSTINC2, A
    movlw 'E'
    movwf POSTINC2, A
    movlw 'R'
    movwf POSTINC2, A

    lfsr 2, GLCD_message
    movlw 12
    call GLCD_Write_Message
    return

GLCD_Print_Note_Label:
    lfsr 2, GLCD_message
    movlw 'N'
    movwf POSTINC2, A
    movlw 'O'
    movwf POSTINC2, A
    movlw 'T'
    movwf POSTINC2, A
    movlw 'E'
    movwf POSTINC2, A
    movlw ':'
    movwf POSTINC2, A
    movlw ' '
    movwf POSTINC2, A

    lfsr 2, GLCD_message
    movlw 6
    call GLCD_Write_Message
    return

GLCD_Print_No_Signal:
    lfsr 2, GLCD_message
    movlw 'N'
    movwf POSTINC2, A
    movlw 'O'
    movwf POSTINC2, A
    movlw ' '
    movwf POSTINC2, A
    movlw 'S'
    movwf POSTINC2, A
    movlw 'I'
    movwf POSTINC2, A
    movlw 'G'
    movwf POSTINC2, A
    movlw 'N'
    movwf POSTINC2, A
    movlw 'A'
    movwf POSTINC2, A
    movlw 'L'
    movwf POSTINC2, A

    lfsr 2, GLCD_message
    movlw 9
    call GLCD_Write_Message
    return

GLCD_Print_Out_Of_Range:
    lfsr 2, GLCD_message
    movlw 'O'
    movwf POSTINC2, A
    movlw 'U'
    movwf POSTINC2, A
    movlw 'T'
    movwf POSTINC2, A
    movlw ' '
    movwf POSTINC2, A
    movlw 'O'
    movwf POSTINC2, A
    movlw 'F'
    movwf POSTINC2, A
    movlw ' '
    movwf POSTINC2, A
    movlw 'R'
    movwf POSTINC2, A
    movlw 'A'
    movwf POSTINC2, A
    movlw 'N'
    movwf POSTINC2, A
    movlw 'G'
    movwf POSTINC2, A
    movlw 'E'
    movwf POSTINC2, A

    lfsr 2, GLCD_message
    movlw 12
    call GLCD_Write_Message
    return

GLCD_Print_Frequency_Label:
    lfsr 2, GLCD_message
    movlw 'F'
    movwf POSTINC2, A
    movlw 'R'
    movwf POSTINC2, A
    movlw 'E'
    movwf POSTINC2, A
    movlw 'Q'
    movwf POSTINC2, A
    movlw ':'
    movwf POSTINC2, A
    movlw ' '
    movwf POSTINC2, A

    lfsr 2, GLCD_message
    movlw 6
    call GLCD_Write_Message
    return

GLCD_Print_FFT_Label:
    lfsr 2, GLCD_message
    movlw 'F'
    movwf POSTINC2, A
    movlw 'F'
    movwf POSTINC2, A
    movlw 'T'
    movwf POSTINC2, A
    movlw ':'
    movwf POSTINC2, A
    movlw ' '
    movwf POSTINC2, A

    lfsr 2, GLCD_message
    movlw 5
    call GLCD_Write_Message
    return

GLCD_Print_Unknown:
    lfsr 2, GLCD_message
    movlw '-'
    movwf POSTINC2, A
    movlw '-'
    movwf POSTINC2, A

    lfsr 2, GLCD_message
    movlw 2
    call GLCD_Write_Message
    return

GLCD_Print_Hz:
    lfsr 2, GLCD_message
    movlw ' '
    movwf POSTINC2, A
    movlw 'H'
    movwf POSTINC2, A
    movlw 'Z'
    movwf POSTINC2, A

    lfsr 2, GLCD_message
    movlw 3
    call GLCD_Write_Message
    return


; Convert note_index (E2 is 0) to a letter, sharp sign and octave.
GLCD_Print_Note_Name:
    movff note_index, GLCD_semitone
    movlw 2
    movwf GLCD_octave, A

GLCD_Find_Octave:
    movlw 12
    subwf GLCD_semitone, W, A
    bnc GLCD_Octave_Ready ;less than 12

    movwf GLCD_semitone, A ;GLCD_semitone = GLCD_semitone - 12
    incf GLCD_octave, F, A
    bra GLCD_Find_Octave

GLCD_Octave_Ready:
    movlw 8
    subwf GLCD_semitone, W, A
    bnc GLCD_Read_Note_Spelling
    incf GLCD_octave, F, A

GLCD_Read_Note_Spelling:
    movlw low(GLCD_note_names)
    movwf TBLPTRL, A
    movlw high(GLCD_note_names)
    movwf TBLPTRH, A
    movlw low highword(GLCD_note_names)
    movwf TBLPTRU, A

    movf GLCD_semitone, W, A
    mullw 2 ; offset = GLCD_semitone * 2

    movf PRODL, W, A
    addwf TBLPTRL, F, A
    movf PRODH, W, A
    addwfc TBLPTRH, F, A
    movlw 0
    addwfc TBLPTRU, F, A

    tblrd *+
    movff TABLAT, GLCD_letter
    tblrd *+
    movff TABLAT, GLCD_sharp

    movf GLCD_letter, W, A
    call GLCD_Send_Byte_D

    movf GLCD_sharp, W, A
    xorlw ' '
    bz GLCD_Print_Octave
    movlw '#'
    call GLCD_Send_Byte_D

GLCD_Print_Octave:
    movf GLCD_octave, W, A
    addlw '0'
    call GLCD_Send_Byte_D
    return

; Convert a 16-bit number to decimal by repeated subtraction.
; Deliberately straightforward rather than optimised.
GLCD_Print_Number:
    clrf GLCD_digits_started, A
    clrf GLCD_force_digit, A
    call GLCD_Digit_10000
    call GLCD_Digit_1000
    call GLCD_Digit_100
    call GLCD_Digit_10
    movlw 1
    movwf GLCD_force_digit, A
    call GLCD_Digit_1
    return

GLCD_Digit_10000:
    movlw 0x10
    movwf GLCD_divisor_l, A
    movlw 0x27
    movwf GLCD_divisor_h, A
    call GLCD_Print_Decimal_Digit
    return

GLCD_Digit_1000:
    movlw 0xE8
    movwf GLCD_divisor_l, A
    movlw 0x03
    movwf GLCD_divisor_h, A
    call GLCD_Print_Decimal_Digit
    return

GLCD_Digit_100:
    movlw 100
    movwf GLCD_divisor_l, A
    clrf GLCD_divisor_h, A
    call GLCD_Print_Decimal_Digit
    return

GLCD_Digit_10:
    movlw 10
    movwf GLCD_divisor_l, A
    clrf GLCD_divisor_h, A
    call GLCD_Print_Decimal_Digit
    return

GLCD_Digit_1:
    movlw 1
    movwf GLCD_divisor_l, A
    clrf GLCD_divisor_h, A
    call GLCD_Print_Decimal_Digit
    return

; Subtract one decimal place repeatedly; restore on underflow.
GLCD_Print_Decimal_Digit:
    clrf GLCD_digit, A

GLCD_Subtract_Again:
    movf GLCD_divisor_l, W, A
    subwf GLCD_number_l, F, A
    movf GLCD_divisor_h, W, A
    subwfb GLCD_number_h, F, A
    bnc GLCD_Restore_Number; subtraction went below zero

    incf GLCD_digit, F, A
    bra GLCD_Subtract_Again

GLCD_Restore_Number:
    movf GLCD_divisor_l, W, A
    addwf GLCD_number_l, F, A
    movf GLCD_divisor_h, W, A
    addwfc GLCD_number_h, F, A

    movf GLCD_digit, F, A
    bnz GLCD_Output_Digit
    movf GLCD_digits_started, F, A
    bnz GLCD_Output_Digit
    movf GLCD_force_digit, F, A
    bz GLCD_Digit_Finished

GLCD_Output_Digit:
    movf GLCD_digit, W, A
    addlw '0'
    call GLCD_Send_Byte_D
    movlw 1
    movwf GLCD_digits_started, A

GLCD_Digit_Finished:
    return

psect note_name_data,space=0,class=CONST,delta=1
GLCD_note_names:
    db 0x45,0x20 ;  0 E
    db 0x46,0x20 ;  1 F
    db 0x46,0x23 ;  2 F#
    db 0x47,0x20 ;  3 G
    db 0x47,0x23 ;  4 G#
    db 0x41,0x20 ;  5 A
    db 0x41,0x23 ;  6 A#
    db 0x42,0x20 ;  7 B
    db 0x43,0x20 ;  8 C
    db 0x43,0x23 ;  9 C#
    db 0x44,0x20 ; 10 D
    db 0x44,0x23 ; 11 D#
