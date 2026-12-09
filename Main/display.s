#include <xc.inc>


global GLCD_Display_Results
extrn GLCD_Clear, GLCD_Set_Page, GLCD_Send_Byte_D, GLCD_Write_Message
extrn rise_count_l, rise_count_h
extrn note_index
extrn FFT_freq_l, FFT_freq_h, HARM_status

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

psect display_code,class=CODE,reloc=2

GLCD_Display_Results: ;Clear the screen and write four rows
    call GLCD_Clear

    movlw 0 ;Start at page 0
    call GLCD_Set_Page
    call GLCD_Print_Title

    movlw 2 ;Note row
    call GLCD_Set_Page
    call GLCD_Print_Note_Line

    movlw 4 ;Measured frequency row
    call GLCD_Set_Page
    call GLCD_Print_Frequency_Line

    movlw 6 ;Final row
    call GLCD_Set_Page
    call GLCD_Print_FFT_Line
    return


GLCD_Print_Note_Line:
    call GLCD_Print_Note_Label

    movf rise_count_l, W, A
    iorwf rise_count_h, W, A ;Check if the measured frequency is zero
    bz GLCD_Print_No_Signal

    movf note_index, W, A
    xorlw 0xFF ;Check for an invalid note
    bz GLCD_Print_Out_Of_Range

    call GLCD_Print_Note_Name
    return


GLCD_Print_Frequency_Line: ;Print the rise count frequency
    call GLCD_Print_Frequency_Label

    movff rise_count_l, GLCD_number_l
    movff rise_count_h, GLCD_number_h
    call GLCD_Print_Number

    call GLCD_Print_Hz
    return


GLCD_Print_FFT_Line: ;Print the frequency received from Python
    call GLCD_Print_FFT_Label

    movf HARM_status, F, A ;Check whether the FFT reply is valid
    bnz GLCD_FFT_Available
    goto GLCD_Print_Unknown

GLCD_FFT_Available: ;Print the valid FFT value
    movff FFT_freq_l, GLCD_number_l
    movff FFT_freq_h, GLCD_number_h
    call GLCD_Print_Number
    call GLCD_Print_Hz
    return

GLCD_Print_Title: ;Write the title into the message buffer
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

GLCD_Print_Note_Label: ;Write the NOTE label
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

GLCD_Print_No_Signal: ;Display no signal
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

GLCD_Print_Out_Of_Range: ;Display out of range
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

GLCD_Print_Frequency_Label: ;Write the FREQ label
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

GLCD_Print_FFT_Label: ;Write the FFT label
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

GLCD_Print_Unknown: ;Show dashes for an invalid result
    lfsr 2, GLCD_message
    movlw '-'
    movwf POSTINC2, A
    movlw '-'
    movwf POSTINC2, A

    lfsr 2, GLCD_message
    movlw 2
    call GLCD_Write_Message
    return

GLCD_Print_Hz: ;Print the frequency unit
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


GLCD_Print_Note_Name: ;Convert the note index to a note name
    movff note_index, GLCD_semitone
    movlw 2
    movwf GLCD_octave, A

GLCD_Find_Octave: ;Subtract 12 semitones for each octave
    movlw 12
    subwf GLCD_semitone, W, A
    bnc GLCD_Octave_Ready ;less than 12

    movwf GLCD_semitone, A ;GLCD_semitone = GLCD_semitone - 12
    incf GLCD_octave, F, A
    bra GLCD_Find_Octave

GLCD_Octave_Ready: ;Adjust the octave when crossing C
    movlw 8
    subwf GLCD_semitone, W, A
    bnc GLCD_Read_Note_Spelling
    incf GLCD_octave, F, A

GLCD_Read_Note_Spelling: ;Point to the note name table
    movlw low(GLCD_note_names)
    movwf TBLPTRL, A
    movlw high(GLCD_note_names)
    movwf TBLPTRH, A
    movlw low highword(GLCD_note_names)
    movwf TBLPTRU, A

    movf GLCD_semitone, W, A
    mullw 2 ;offset = GLCD_semitone * 2

    movf PRODL, W, A
    addwf TBLPTRL, F, A
    movf PRODH, W, A
    addwfc TBLPTRH, F, A
    movlw 0
    addwfc TBLPTRU, F, A

    tblrd *+
    movff TABLAT, GLCD_letter ;Read the note letter
    tblrd *+
    movff TABLAT, GLCD_sharp ;Read the sharp sign

    movf GLCD_letter, W, A
    call GLCD_Send_Byte_D

    movf GLCD_sharp, W, A
    xorlw ' '
    bz GLCD_Print_Octave
    movlw '#'
    call GLCD_Send_Byte_D

GLCD_Print_Octave: ;Convert the octave to ASCII
    movf GLCD_octave, W, A
    addlw '0'
    call GLCD_Send_Byte_D
    return

GLCD_Print_Number: ;Convert a 16-bit number to decimal
    clrf GLCD_digits_started, A
    call GLCD_Digit_10000
    call GLCD_Digit_1000
    call GLCD_Digit_100
    call GLCD_Digit_10
    movlw 1
    movwf GLCD_digits_started, A ;Always print the units digit
    call GLCD_Digit_1
    return

GLCD_Digit_10000: ;Ten thousands digit
    movlw 0x10
    movwf GLCD_divisor_l, A
    movlw 0x27
    movwf GLCD_divisor_h, A
    call GLCD_Print_Decimal_Digit
    return

GLCD_Digit_1000: ;Thousands digit
    movlw 0xE8
    movwf GLCD_divisor_l, A
    movlw 0x03
    movwf GLCD_divisor_h, A
    call GLCD_Print_Decimal_Digit
    return

GLCD_Digit_100: ;Hundreds digit
    movlw 100
    movwf GLCD_divisor_l, A
    clrf GLCD_divisor_h, A
    call GLCD_Print_Decimal_Digit
    return

GLCD_Digit_10: ;Tens digit
    movlw 10
    movwf GLCD_divisor_l, A
    clrf GLCD_divisor_h, A
    call GLCD_Print_Decimal_Digit
    return

GLCD_Digit_1: ;Units digit
    movlw 1
    movwf GLCD_divisor_l, A
    clrf GLCD_divisor_h, A
    call GLCD_Print_Decimal_Digit
    return

GLCD_Print_Decimal_Digit:
    clrf GLCD_digit, A

GLCD_Subtract_Again: ;Subtract the current divisor repeatedly
    movf GLCD_divisor_l, W, A
    subwf GLCD_number_l, F, A
    movf GLCD_divisor_h, W, A
    subwfb GLCD_number_h, F, A
    bnc GLCD_Restore_Number;subtraction went below zero

    incf GLCD_digit, F, A
    bra GLCD_Subtract_Again

GLCD_Restore_Number: ;Restore the value after underflow
    movf GLCD_divisor_l, W, A
    addwf GLCD_number_l, F, A
    movf GLCD_divisor_h, W, A
    addwfc GLCD_number_h, F, A

    movf GLCD_digit, F, A
    bnz GLCD_Output_Digit
    movf GLCD_digits_started, F, A
    bz GLCD_Digit_Finished

GLCD_Output_Digit: ;Convert the digit to ASCII and display it
    movf GLCD_digit, W, A
    addlw '0'
    call GLCD_Send_Byte_D
    movlw 1
    movwf GLCD_digits_started, A

GLCD_Digit_Finished:
    return

psect note_name_data,space=0,class=CONST,delta=1
GLCD_note_names: ;Two bytes per note: letter and sharp sign
    db 0x45,0x20 ; 0 E
    db 0x46,0x20 ; 1 F
    db 0x46,0x23 ; 2 F#
    db 0x47,0x20 ; 3 G
    db 0x47,0x23 ; 4 G#
    db 0x41,0x20 ; 5 A
    db 0x41,0x23 ; 6 A#
    db 0x42,0x20 ; 7 B
    db 0x43,0x20 ; 8 C
    db 0x43,0x23 ; 9 C#
    db 0x44,0x20 ;10 D
    db 0x44,0x23 ;11 D#
