#include <xc.inc>

extrn pic_setup, GLCD_Setup, timer1_setup
extrn count_rises, find_note, GLCD_Display_Results

psect code, abs

rst:
    org 0x0000
    goto start

start:
    call pic_setup
    call GLCD_Setup
    call timer1_setup

main_loop:
    call count_rises
    call find_note
    call GLCD_Display_Results
    goto main_loop

    end rst
