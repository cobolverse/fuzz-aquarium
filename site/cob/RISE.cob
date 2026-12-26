       IDENTIFICATION DIVISION.
       PROGRAM-ID. RISE.
      * Bubbles: a vertex program, one CALL per bubble, drawn as
      * points. They rise from the sand and wobble as they go.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01 HASH-A               COMP-1.
       01 HASH-B               COMP-1.
       01 HEIGHT               COMP-1.
       LINKAGE SECTION.
       01 FRAME.
          05 SCREEN-W          COMP-1.
          05 SCREEN-H          COMP-1.
          05 CLOCK             COMP-1.
       01 VERTEX.
          05 VERTEX-NO         PIC S9(9) COMP-5.
       01 PLACE.
          05 PLACE-X           COMP-1.
          05 PLACE-Y           COMP-1.
       01 POINT-SIZE           COMP-1.
       01 GLINT.
          05 GLINT-A           COMP-1.
       PROCEDURE DIVISION USING FRAME VERTEX PLACE POINT-SIZE GLINT.
       LET-ONE-GO.
           COMPUTE HASH-A = FUNCTION FRACTION-PART(FUNCTION ABS(
                  FUNCTION SIN(VERTEX-NO * 12.9898) * 43758.547))
           COMPUTE HASH-B = FUNCTION FRACTION-PART(FUNCTION ABS(
                  FUNCTION SIN(VERTEX-NO * 78.233) * 12543.913))
           COMPUTE HEIGHT = FUNCTION MOD(CLOCK * (0.05 + 0.09 * HASH-B)
                          + HASH-A * 7, 2.3) - 0.95
           COMPUTE PLACE-X = HASH-A * 2.2 - 1.1
                  + 0.025 * FUNCTION SIN(CLOCK * (1.5 + HASH-B)
                  + VERTEX-NO)
           MOVE HEIGHT TO PLACE-Y
           COMPUTE POINT-SIZE = (2.5 + 9 * HASH-B ** 3)
                  * SCREEN-H / 700
           COMPUTE GLINT-A = 0.25 + 0.4 * HASH-B
           GOBACK.
