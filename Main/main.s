#include <xc.inc>

extrn pic_setup, timer1_setup, GLCD_Setup
extrn count_rises, find_note, GLCD_Display_Results

psect resetVec,class=CODE,reloc=2

resetVec:
    goto main

psect main,class=CODE,reloc=2

main:
    call pic_setup
    call GLCD_Setup
    call timer1_setup

main_loop:
    call count_rises
    call find_note
    call GLCD_Display_Results
    bra main_loop

end resetVec
