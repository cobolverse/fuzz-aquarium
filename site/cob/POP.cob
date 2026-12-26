       IDENTIFICATION DIVISION.
       PROGRAM-ID. POP.
      * One bubble: a bright rim and a glint, clear in the middle.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01 R                    COMP-1.
       01 RIM                  COMP-1.
       LINKAGE SECTION.
       01 GLINT.
          05 GLINT-A           COMP-1.
       01 POINT-AT.
          05 POINT-X           COMP-1.
          05 POINT-Y           COMP-1.
       01 COLOR-OUT.
          05 OUT-R             COMP-1.
          05 OUT-G             COMP-1.
          05 OUT-B             COMP-1.
          05 OUT-A             COMP-1.
       PROCEDURE DIVISION USING GLINT POINT-AT COLOR-OUT.
       SHINE.
           COMPUTE R = FUNCTION SQRT((POINT-X - 0.5) ** 2
                                   + (POINT-Y - 0.5) ** 2) * 2
           MOVE 0 TO OUT-A
           MOVE 0.75 TO OUT-R
           MOVE 0.92 TO OUT-G
           MOVE 1 TO OUT-B
           IF R < 1
               COMPUTE RIM = FUNCTION MAX(0, 1 - FUNCTION ABS(R - 0.82)
                           / 0.18)
               COMPUTE OUT-A = GLINT-A * (RIM + 0.12)
               IF (POINT-X - 0.36) ** 2 + (POINT-Y - 0.64) ** 2 < 0.012
                   MOVE GLINT-A TO OUT-A
               END-IF
           END-IF
           GOBACK.
