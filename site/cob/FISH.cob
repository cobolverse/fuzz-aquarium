       IDENTIFICATION DIVISION.
       PROGRAM-ID. FISH.
      * A vertex program, CALLed six times for each fish: the two
      * triangles of a card that SCALES paints the fish on. One
      * instance is one crustsmith program. PATHS says how it swims
      * and MARKS what each compiler made of it.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01 CORNER-U             COMP-1.
       01 CORNER-V             COMP-1.
       01 HALF-LONG            COMP-1.
       01 FISH-NO              PIC S9(9) COMP-5.
       01 HERE.
          05 HERE-CLOCK        COMP-1.
          05 HERE-LANE         COMP-1.
          05 HERE-SPEED        COMP-1.
          05 HERE-PHASE        COMP-1.
          05 HERE-SICK         COMP-1.
          05 HERE-X            COMP-1.
          05 HERE-Y            COMP-1.
          05 HERE-FACING       COMP-1.
          05 HERE-BEND         COMP-1.
       LINKAGE SECTION.
       01 FRAME.
          05 SCREEN-W          COMP-1.
          05 SCREEN-H          COMP-1.
          05 CLOCK             COMP-1.
          05 CHOSEN            COMP-1.
          05 LIT               COMP-1.
       01 VERTEX.
          05 VERTEX-NO         PIC S9(9) COMP-5.
          05 INSTANCE-NO       PIC S9(9) COMP-5.
       01 PATHS.
          05 PATH OCCURS 256 TIMES.
             10 PATH-LANE      COMP-1.
             10 PATH-SPEED     COMP-1.
             10 PATH-PHASE     COMP-1.
             10 PATH-SIZE      COMP-1.
       01 MARKS.
          05 MARK OCCURS 256 TIMES.
             10 MARK-1         COMP-1.
             10 MARK-2         COMP-1.
             10 MARK-3         COMP-1.
             10 MARK-4         COMP-1.
       01 PLACE.
          05 PLACE-X           COMP-1.
          05 PLACE-Y           COMP-1.
       01 SKIN.
          05 SKIN-U            COMP-1.
          05 SKIN-V            COMP-1.
       01 STRIPES.
          05 STRIPE-1          COMP-1.
          05 STRIPE-2          COMP-1.
          05 STRIPE-3          COMP-1.
          05 STRIPE-4          COMP-1.
       01 LOOK.
          05 LOOK-BEND         COMP-1.
          05 LOOK-PICKED       COMP-1.
          05 LOOK-DIM          COMP-1.
          05 LOOK-DEPTH        COMP-1.
       PROCEDURE DIVISION USING FRAME VERTEX PATHS MARKS PLACE SKIN
                                STRIPES LOOK.
       PLACE-A-CORNER.
           COMPUTE FISH-NO = INSTANCE-NO + 1
           PERFORM PICK-THE-CORNER
           MOVE MARK-1(FISH-NO) TO STRIPE-1
           MOVE MARK-2(FISH-NO) TO STRIPE-2
           MOVE MARK-3(FISH-NO) TO STRIPE-3
           MOVE MARK-4(FISH-NO) TO STRIPE-4
      *    A fish is sick when a compiler printed something else or
      *    fell over: verdicts 1 and 2.
           MOVE 0 TO HERE-SICK
           IF STRIPE-1 = 1 OR 2 OR STRIPE-2 = 1 OR 2
              OR STRIPE-3 = 1 OR 2 OR STRIPE-4 = 1 OR 2
               MOVE 1 TO HERE-SICK
           END-IF
           MOVE CLOCK TO HERE-CLOCK
           MOVE PATH-LANE(FISH-NO) TO HERE-LANE
           MOVE PATH-SPEED(FISH-NO) TO HERE-SPEED
           MOVE PATH-PHASE(FISH-NO) TO HERE-PHASE
           CALL "SWIM" USING HERE
      *    The card: twice as long as it is high, in screen heights,
      *    flipped so the head leads.
           COMPUTE HALF-LONG = PATH-SIZE(FISH-NO) * 0.085
           COMPUTE PLACE-X = HERE-X + CORNER-U * HALF-LONG * 1.15
                  * HERE-FACING * SCREEN-H / SCREEN-W
           COMPUTE PLACE-Y = HERE-Y + CORNER-V * HALF-LONG * 0.62
           MOVE CORNER-U TO SKIN-U
           MOVE CORNER-V TO SKIN-V
           MOVE HERE-BEND TO LOOK-BEND
           MOVE PATH-LANE(FISH-NO) TO LOOK-DEPTH
           MOVE 0 TO LOOK-PICKED
           IF CHOSEN = INSTANCE-NO
               MOVE 1 TO LOOK-PICKED
           END-IF
           PERFORM DIM-THE-OTHERS
           GOBACK.
       PICK-THE-CORNER.
           MOVE -1.15 TO CORNER-U CORNER-V
           EVALUATE VERTEX-NO
               WHEN 1
                   MOVE 1.15 TO CORNER-U
               WHEN 2
                   MOVE 1.15 TO CORNER-U CORNER-V
               WHEN 4
                   MOVE 1.15 TO CORNER-U CORNER-V
               WHEN 5
                   MOVE 1.15 TO CORNER-V
           END-EVALUATE.
       DIM-THE-OTHERS.
      *    With a compiler lit in the legend, the fish it agrees on
      *    fade back.
           MOVE 0 TO LOOK-DIM
           EVALUATE LIT
               WHEN 1
                   IF STRIPE-1 = 0 MOVE 1 TO LOOK-DIM END-IF
               WHEN 2
                   IF STRIPE-2 = 0 MOVE 1 TO LOOK-DIM END-IF
               WHEN 3
                   IF STRIPE-3 = 0 MOVE 1 TO LOOK-DIM END-IF
               WHEN 4
                   IF STRIPE-4 = 0 MOVE 1 TO LOOK-DIM END-IF
           END-EVALUATE.
