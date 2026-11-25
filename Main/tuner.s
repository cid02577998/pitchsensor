#include <xc.inc>

global find_note, note_index, reference_l, reference_h
extrn rise_count_l, rise_count_h
extrn note_table
psect udata_acs

note_index:    ds 1
reference_l:   ds 1
reference_h:   ds 1
threshold_l:   ds 1
threshold_h:   ds 1
notes_left:    ds 1

psect tuner_code,class=CODE,reloc=2

find_note:
    movlw 0xFF
    movwf note_index, A
    clrf reference_l, A
    clrf reference_h, A

    movf rise_count_h, W, A
    bnz start_search

    movlw 81
    subwf rise_count_l, W, A
    bnc invalid_note


start_search:
    movlw low(note_table)
    movwf BANKMASK(TBLPTRL), A
    movlw high(note_table)
    movwf BANKMASK(TBLPTRH), A
    movlw low highword(note_table)
    movwf BANKMASK(TBLPTRU), A

    clrf note_index, A
    movlw 49
    movwf notes_left, A


read_next_note:
    tblrd *+
    movff TABLAT, threshold_l
    tblrd *+
    movff TABLAT, threshold_h

    movf threshold_h, W, A
    subwf rise_count_h, W, A ;measured high - threshold high
    bnc note_found ;measured high is smaller
    bz compare_low_byte ;high bytes are equal
    bra skip_note ;measured high is larger


compare_low_byte:
    movf threshold_l, W, A
    subwf rise_count_l, W, A ;measured low - threshold low
    bnc note_found ;measured low is smaller
    bz note_found ;measured low is equal
    bra skip_note ;measured low is larger


skip_note:
    tblrd *+
    tblrd *+

    incf note_index, F, A
    decfsz notes_left, F, A
    bra read_next_note

    bra invalid_note ;if measured note is above E6


note_found:
    tblrd *+
    movff TABLAT, reference_l
    tblrd *+
    movff TABLAT, reference_h
    return


invalid_note:
    movlw 0xFF
    movwf note_index, A
    clrf reference_l, A
    clrf reference_h, A
    return
