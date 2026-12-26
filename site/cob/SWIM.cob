       IDENTIFICATION DIVISION.
       PROGRAM-ID. SWIM.
      * Where a fish is. The vertex program FISH calls it on the GPU
      * for every corner of every fish, and the page runs the same
      * COBOL on the CPU, compiled to JavaScript, to find the fish
      * under your finger.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01 TRAVEL               COMP-1.
       LINKAGE SECTION.
       01 SWIM-ARGS.
          05 SWIM-CLOCK        COMP-1.
          05 SWIM-LANE         COMP-1.
          05 SWIM-SPEED        COMP-1.
          05 SWIM-PHASE        COMP-1.
          05 SWIM-SICK         COMP-1.
          05 SWIM-X            COMP-1.
          05 SWIM-Y            COMP-1.
          05 SWIM-FACING       COMP-1.
          05 SWIM-BEND         COMP-1.
       PROCEDURE DIVISION USING SWIM-ARGS.
       FOLLOW-THE-CURRENT.
      *    Across the tank and round again: 2.8 wide, from -1.4.
           COMPUTE TRAVEL = FUNCTION MOD(SWIM-PHASE * 2.8
                  + SWIM-CLOCK * FUNCTION ABS(SWIM-SPEED), 2.8) - 1.4
           IF SWIM-SPEED < 0
               COMPUTE SWIM-X = 0 - TRAVEL
               MOVE -1 TO SWIM-FACING
           ELSE
               MOVE TRAVEL TO SWIM-X
               MOVE 1 TO SWIM-FACING
           END-IF
      *    A lazy rise and fall, and a twitch for a fish whose
      *    compilers can't agree on it.
           COMPUTE SWIM-Y = -0.74 + SWIM-LANE * 1.5
                  + 0.035 * FUNCTION SIN(SWIM-CLOCK * 0.7
                                         + SWIM-PHASE * 40)
                  + SWIM-SICK * 0.012
                  * FUNCTION SIN(SWIM-CLOCK * 9 + SWIM-PHASE * 90)
           COMPUTE SWIM-BEND = SWIM-CLOCK
                  * (5 + 40 * FUNCTION ABS(SWIM-SPEED))
                  + SWIM-PHASE * 30
           GOBACK.
