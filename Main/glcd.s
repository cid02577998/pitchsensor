#include <xc.inc>

global GLCD_Clear, GLCD_Set_Page, GLCD_Both
global GLCD_Write_Message, GLCD_Send_Byte_D
global GLCD_Send_Byte_I, GLCD_Send_Pixel_Byte, GLCD_Enable
global GLCD_delay_ms

psect udata_acs

GLCD_counter:       ds 1
GLCD_tmp:           ds 1
GLCD_page:          ds 1
GLCD_char_count:    ds 1
GLCD_font_count:    ds 1
GLCD_clear_count:   ds 1
GLCD_cnt_l:         ds 1
GLCD_cnt_h:         ds 1
GLCD_ms_count:      ds 1

psect GLCD_code,class=CODE,reloc=2

GLCD_Left: ;Select the left display
    bcf LATB, 0, A
    bsf LATB, 1, A
    return

GLCD_Right: ;Select the right display
    bsf LATB, 0, A
    bcf LATB, 1, A
    return

GLCD_Both: ;Select both display
    bcf LATB, 0, A
    bcf LATB, 1, A
    return

GLCD_Send_Byte_I:
    bcf LATB, 2, A ;Instruction mode
    bra GLCD_Output_Byte

GLCD_Send_Pixel_Byte:
    bsf LATB, 2, A ;Pixel data mode

GLCD_Output_Byte:
    movwf LATD, A ;Write the byte
    call GLCD_Enable
    return

GLCD_Enable:
    call GLCD_delay_1us
    bsf LATB, 4, A ;Raise Enable
    call GLCD_delay_1us
    bcf LATB, 4, A ;Lower Enable to write the byte
    call GLCD_delay_short
    return

GLCD_Clear:
    call GLCD_Both ;Clear both halves together
    clrf GLCD_page, A

GLCD_Clear_Page:
    movf GLCD_page, W, A
    addlw 0xB8 ;Select the page
    call GLCD_Send_Byte_I
    movlw 0x40 ;Select column zero
    call GLCD_Send_Byte_I

    movlw 64 ;64 columns per controller
    movwf GLCD_clear_count, A

GLCD_Clear_Column: ;Write zero to each column
    movlw 0
    call GLCD_Send_Pixel_Byte
    decfsz GLCD_clear_count, F, A
    bra GLCD_Clear_Column

    incf GLCD_page, F, A
    movlw 8 ;Repeat for all 8 pages
    cpfseq GLCD_page, A
    bra GLCD_Clear_Page
    return

GLCD_Set_Page: ;Start writing at the left of a page
    movwf GLCD_page, A
    clrf GLCD_char_count, A
    call GLCD_Left
    movf GLCD_page, W, A
    addlw 0xB8
    call GLCD_Send_Byte_I
    movlw 0x40
    call GLCD_Send_Byte_I
    return


GLCD_Write_Message: ;Write a message from FSR2
    movwf GLCD_counter, A
GLCD_Loop_message:
    movf POSTINC2, W, A
    call GLCD_Send_Byte_D
    decfsz GLCD_counter, F, A
    bra GLCD_Loop_message
    return

GLCD_Send_Byte_D: ;Convert an ASCII character to pixels
    movwf GLCD_tmp, A

    movf GLCD_char_count, W, A
    xorlw 10;10 characters fit on the left half
    bnz GLCD_Keep_Left_Half

    call GLCD_Right ;Switch to the right controller
    movf GLCD_page, W, A
    addlw 0xB8
    call GLCD_Send_Byte_I
    movlw 0x40
    call GLCD_Send_Byte_I

GLCD_Keep_Left_Half:
    movf GLCD_tmp, W, A
    addlw -32 ;Convert ASCII to a font index
    mullw 5 ;Five bytes per character

    movlw low(GLCD_font_table) ;Load the font table address
    movwf TBLPTRL, A
    movlw high(GLCD_font_table)
    movwf TBLPTRH, A
    movlw low highword(GLCD_font_table)
    movwf TBLPTRU, A

    movf PRODL, W, A
    addwf TBLPTRL, F, A ;Add the character offset
    movf PRODH, W, A
    addwfc TBLPTRH, F, A
    movlw 0
    addwfc TBLPTRU, F, A

    movlw 5
    movwf GLCD_font_count, A 
GLCD_Loop_font: ;Read and display each font column
    tblrd *+ ;Read byte and increment TBLPTR
    movf TABLAT, W, A
    call GLCD_Send_Pixel_Byte
    decfsz GLCD_font_count, F, A
    bra GLCD_Loop_font

    movlw 0
    call GLCD_Send_Pixel_Byte
    incf GLCD_char_count, F, A ;Count the displayed characters
    return

GLCD_delay_short: ;Short delay after writing to the GLCD
    movlw 1
    movwf GLCD_cnt_h, A
GLCD_short_outer:
    movlw 160
    movwf GLCD_cnt_l, A
GLCD_short_inner:
    nop
    decfsz GLCD_cnt_l, F, A
    bra GLCD_short_inner
    decfsz GLCD_cnt_h, F, A
    bra GLCD_short_outer
    return

GLCD_delay_ms: ;Delay in 1ms
    movwf GLCD_ms_count, A
GLCD_ms_loop:
    movlw 16
    movwf GLCD_cnt_h, A
GLCD_delay_outer:
    movlw 249
    movwf GLCD_cnt_l, A
GLCD_delay_inner:
    nop
    decfsz GLCD_cnt_l, F, A
    bra GLCD_delay_inner
    decfsz GLCD_cnt_h, F, A
    bra GLCD_delay_outer
    decfsz GLCD_ms_count, F, A
    bra GLCD_ms_loop
    return

GLCD_delay_1us: ;Delay in 1μs
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    return

psect GLCD_font,space=0,class=CONST,delta=1

GLCD_font_table: ;Five pixel columns for each ASCII character
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 32  
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 33 !
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 34 "
    db 0x14,0x7F,0x14,0x7F,0x14 ;ASCII 35 #
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 36 $
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 37 %
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 38 &
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 39 '
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 40 (
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 41 )
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 42 *
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 43 +
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 44 ,
    db 0x08,0x08,0x08,0x08,0x08 ;ASCII 45 -
    db 0x00,0x60,0x60,0x00,0x00 ;ASCII 46 .
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 47 /
    db 0x3E,0x51,0x49,0x45,0x3E ;ASCII 48 0
    db 0x00,0x42,0x7F,0x40,0x00 ;ASCII 49 1
    db 0x42,0x61,0x51,0x49,0x46 ;ASCII 50 2
    db 0x21,0x41,0x45,0x4B,0x31 ;ASCII 51 3
    db 0x18,0x14,0x12,0x7F,0x10 ;ASCII 52 4
    db 0x27,0x45,0x45,0x45,0x39 ;ASCII 53 5
    db 0x3C,0x4A,0x49,0x49,0x30 ;ASCII 54 6
    db 0x01,0x71,0x09,0x05,0x03 ;ASCII 55 7
    db 0x36,0x49,0x49,0x49,0x36 ;ASCII 56 8
    db 0x06,0x49,0x49,0x29,0x1E ;ASCII 57 9
    db 0x00,0x36,0x36,0x00,0x00 ;ASCII 58 :
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 59 ;
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 60 <
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 61 =
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 62 >
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 63 ?
    db 0x00,0x00,0x00,0x00,0x00 ;ASCII 64 @
    db 0x7E,0x11,0x11,0x11,0x7E ;ASCII 65 A
    db 0x7F,0x49,0x49,0x49,0x36 ;ASCII 66 B
    db 0x3E,0x41,0x41,0x41,0x22 ;ASCII 67 C
    db 0x7F,0x41,0x41,0x22,0x1C ;ASCII 68 D
    db 0x7F,0x49,0x49,0x49,0x41 ;ASCII 69 E
    db 0x7F,0x09,0x09,0x09,0x01 ;ASCII 70 F
    db 0x3E,0x41,0x49,0x49,0x7A ;ASCII 71 G
    db 0x7F,0x08,0x08,0x08,0x7F ;ASCII 72 H
    db 0x00,0x41,0x7F,0x41,0x00 ;ASCII 73 I
    db 0x20,0x40,0x41,0x3F,0x01 ;ASCII 74 J
    db 0x7F,0x08,0x14,0x22,0x41 ;ASCII 75 K
    db 0x7F,0x40,0x40,0x40,0x40 ;ASCII 76 L
    db 0x7F,0x02,0x0C,0x02,0x7F ;ASCII 77 M
    db 0x7F,0x04,0x08,0x10,0x7F ;ASCII 78 N
    db 0x3E,0x41,0x41,0x41,0x3E ;ASCII 79 O
    db 0x7F,0x09,0x09,0x09,0x06 ;ASCII 80 P
    db 0x3E,0x41,0x51,0x21,0x5E ;ASCII 81 Q
    db 0x7F,0x09,0x19,0x29,0x46 ;ASCII 82 R
    db 0x46,0x49,0x49,0x49,0x31 ;ASCII 83 S
    db 0x01,0x01,0x7F,0x01,0x01 ;ASCII 84 T
    db 0x3F,0x40,0x40,0x40,0x3F ;ASCII 85 U
    db 0x1F,0x20,0x40,0x20,0x1F ;ASCII 86 V
    db 0x7F,0x20,0x18,0x20,0x7F ;ASCII 87 W
    db 0x63,0x14,0x08,0x14,0x63 ;ASCII 88 X
    db 0x07,0x08,0x70,0x08,0x07 ;ASCII 89 Y
    db 0x61,0x51,0x49,0x45,0x43 ;ASCII 90 Z
