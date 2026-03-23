#include "P16F877A.inc"
cblock 0x30 
DCounter1,TimerL,TimerH,COUNTER,flag,qoutient,TEMP,TEMP2,COUNT_svn_seg,mini_var,value,high_value,low_value 
endc  ;declared variables 
 	
	org 0x00 
 	goto MAIN 
 	org 0x04 
 	goto ISR 

MAIN   
;RB0~input for external interupt 
;RB1~output for transmitter 
;RB2~input for echo  
;RB3 and RB4 outputs for the motor 
;RB5 &RB6 outputs to enter 7 seg drivers
;RB7 output for green in rgb
 ; bank 1 
 	bsf STATUS,RP0 
 	movlw d'5' 	;0000 0101		
 	movwf TRISB 
 ;TRISC for sevenSegmentDisplay
 	clrf TRISC
 ;TRISD & RB7 & RC7 for barograph
 	clrf TRISD
	bsf PIE1,TMR1IE
 	bcf STATUS,RP0
 ; timers & their enables
 	bsf INTCON,GIE 
 	bsf INTCON,INTE
 	bsf PIE1,TMR1IE
	bcf PIR1,TMR1IF
	bcf INTCON,INTF
 ; basic loop
loop  
 ; transmitter signal
	clrf TMR1L
	clrf TMR1H
	bsf PORTB,RB1  
  	call delay_nine_micro
  	bcf PORTB,RB1
    bsf T1CON,TMR1ON
 ;check if the echo is zero
echozero 
	btfsc PIR1 , TMR1IF 
	goto ISR
 	btfsc PORTB,RB2 
 	goto echozero
	; if the echo is zero stop the timer and goto DES
 	bcf T1CON,TMR1ON   

 ; DESTANCE CALCULATION
DES
	clrf flag
	clrf qoutient
    movf TMR1L, W
    movwf TimerL
    movf TMR1H, W
    movwf TimerH
repeat_loop
    bcf STATUS, C
	bcf STATUS, Z
    movlw d'58'
    subwf TimerL, f
    btfss STATUS, C
	goto borrow     ; comes here if there is a borrow (now check if low<58 && high=0) if yes don't increment if no incf
ret	incf qoutient, f
    goto repeat_loop ; Repeat the loop
borrow
	decf TimerH, f ; decrement TimerH if borrow occurred (C=0)
	movlw 0xFF
	xorwf TimerH,w
	btfsc STATUS,Z ;if z=1 (all ones)finish
	goto finish
	btfss flag,0 ;number is now less than 0 
	;if set check carry only and if clear check zero
	goto zero
	goto carry
zero
	btfss STATUS, Z ;check if TimerH is zero(if TimerH is zero (set) then check for low, otherwise return)
	goto ret ; return to increment if low>58 or high!=0
	bsf flag,0
	goto carry
carry
	movlw 0xFF
	xorwf TimerH,w
	btfsc STATUS,Z ;if z=1 (all ones)finish
	goto finish
	bcf STATUS ,C
	movlw d'58' 
	subwf TimerL,w
    btfsc STATUS, C ;if c=0 then neg (borrow)
 	goto ret
finish
	goto start
label
    movf qoutient, W 
    sublw d'50'  
    btfss STATUS,Z 
    goto moveMotor
    bsf PIR1,INTF   ;enable flag for external interupt
    goto loop 

moveMotor
	btfss STATUS,C
	goto MOVE_FORWARD
	goto MOVE_BACKWARD
MOVE_FORWARD
	bcf PORTB, RB3
 	bsf PORTB,RB4 ; MOVE MOTOR FORWARD
	goto loop
MOVE_BACKWARD
	bcf PORTB, RB4
 	bsf PORTB,RB3  ; MOVE MOTOR BACKWARD
 	goto loop
 ; 9MICRO for transmitter
delay_nine_micro
	movlw 0X01
	movwf DCounter1
iterate
	decfsz DCounter1, 1
	goto iterate
	nop	
	return
 ; code for seven segment display
start
	clrf COUNT_svn_seg
	movf qoutient,w
    movwf mini_var
	movwf value
    ; Initialize high_value and low_value to 0
    CLRF  high_value
    CLRF  low_value
	goto loop2
	
loop2 
	movwf value  ;value=9
	movlw d'10'
	subwf value, f ;value=9-10
	btfss STATUS,C ;if c=1 keep looping
	goto bor
	incf high_value,f
	movf value,w
	movwf mini_var
	goto loop2

bor
	movf mini_var,w
	movwf low_value
	goto barograph
ret2
	;goto RGB

seven_segment
	bsf PORTB,5	;RB5 IS DRIVER FOR LOW_VALUE
	bcf PORTB,6	
	movf low_value,w
	call table
	movwf PORTC
	call delay5_micro
	bcf PORTB,5	
	bsf PORTB,6	;RB6 IS DRIVER FOR HIGH_VALUE
	movf high_value,w
	call table
	movwf PORTC
	call delay5_micro
	; check if 1 sec elapsed
	incf COUNT_svn_seg, F
	sublw d'50'
	subwf qoutient,w
	btfsc STATUS,Z
	goto STOP_MOTOR
	movf COUNT_svn_seg, W
	sublw d'50'
	btfss STATUS, Z
	goto seven_segment
	goto label

; ISRS
ISR 
   movwf TEMP
   swapf STATUS,w 
   movf TEMP2

continue
   btfsc INTCON, INTF 
   goto ISR_STOP_MOTOR 
   btfsc PIR1,TMR1IF
   goto INT_TIMER  
   swapf TEMP2,W 
   movwf STATUS 
   movf TEMP,W 
   retfie 

ISR_STOP_MOTOR  
; AS LONG AS RB0 IS SET HIGH/PUSH THE BUTTON- STAY IN ISR   
	movlw d'50'
	subwf qoutient,w
check	
	btfss STATUS,Z     ;IF DES=50 (Z=1) GOTO STOP MOTOR, ELSE CHECK IF BUTTON IS HIGH
	btfsc PORTB,0      ;SKIP IF SET HIGH/BUTTON IS PUSHED
	goto STOP_MOTOR
	bsf PORTB,RB3
	bsf PORTB,RB4
	bcf INTCON, INTF    ;IF CLEAR GOTO CONTINUE BUT CHECK IF DIS=50 TO STAY IN INTERRUPT, IF HIGH STOP THE MOTOR
	goto continue
STOP_MOTOR
	bcf PORTB,RB3
	bcf PORTB,RB4
	goto check
	;stop motor-h bridge as long as DIS=50 OR RB0=1
INT_TIMER
	bcf PIR1, TMR1IF
	call loop
	goto continue
;end of ISR
  
;RGB
;	movlw d'50'
;	subwf qoutient,w
;	btfsc STATUS, Z
;	goto green
;	goto red
	
;red
;	bsf PORTC, 7
;	bcf PORTB, 7
;	goto seven_segment
;green
;	bsf PORTB, 7	
;	bcf PORTC, 7
;	goto seven_segment

delay5_micro
 	nop
 	nop
 	nop
 	return

 ; barograph code
barograph
	clrf STATUS
	movlw d'8'
	subwf high_value,w   ;high_value-8	
	btfsc STATUS,C   ;if there is borrow like 7-8 (c=0) goto baro_table
	goto nine_eight_ten
	;btfsc STATUS, Z ; if high=8 goto baro_table
	movf high_value,w
	call baro_table
	movwf PORTD
	goto ret2

nine_eight_ten
	movlw b'11111111'
	movwf PORTD
	movlw d'8'
	btfsc STATUS ,Z
	goto ret2
	btfsc high_value,0  ;9=1001 / 10=1010
	goto nine
	bsf PORTC,7
	bsf PORTB,7
	goto ret2 
nine	
	bsf PORTB,7
	goto ret2

baro_table	
	addwf PCL,F
	retlw b'00000000'
	retlw b'00000001'
	retlw b'00000011'
	retlw b'00000111'
	retlw b'00001111'
	retlw b'00011111'
	retlw b'00111111'
	retlw b'01111111'
	retlw b'11111111' 
;end of barograph code

;table of seven segment 
table  
	addwf PCL, F
	retlw b'00111111' ;0
	retlw b'00000110' ;1
	retlw b'01011011' ;2
	retlw b'01001111' ;3
	retlw b'01100110' ;4
	retlw b'01101101' ;5
	retlw b'01111101' ;6
	retlw b'00000111' ;7 
	retlw b'01111111' ;8
	retlw b'01101111' ;9
END