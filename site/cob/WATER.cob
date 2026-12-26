       IDENTIFICATION DIVISION.
       PROGRAM-ID. WATER.
      * The tank: light from the top, ripples of it on everything,
      * kelp in the back and sand on the floor. One CALL per pixel.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 KELP-COUNT           PIC S9(4) COMP-5 VALUE 9.
       LOCAL-STORAGE SECTION.
       01 X                    COMP-1.
       01 Y                    COMP-1.
       01 HIGH                 COMP-1.
       01 LIGHT                COMP-1.
       01 RAYS                 COMP-1.
       01 RIPPLE               COMP-1.
       01 FLOOR                COMP-1.
       01 STALK                COMP-1.
       01 SWAY                 COMP-1.
       01 K                    PIC S9(4) COMP-5.
       LINKAGE SECTION.
       01 FRAME.
          05 SCREEN-W          COMP-1.
          05 SCREEN-H          COMP-1.
          05 CLOCK             COMP-1.
       01 PIXEL.
          05 PIXEL-X           COMP-1.
          05 PIXEL-Y           COMP-1.
       01 COLOR-OUT.
          05 OUT-R             COMP-1.
          05 OUT-G             COMP-1.
          05 OUT-B             COMP-1.
       PROCEDURE DIVISION USING FRAME PIXEL COLOR-OUT.
       FILL-THE-TANK.
      *    Measured in screen heights, so the tank looks the same at
      *    any size.
           COMPUTE X = PIXEL-X / SCREEN-H
           COMPUTE Y = PIXEL-Y / SCREEN-H
           COMPUTE HIGH = PIXEL-Y / SCREEN-H
      *    Deep blue at the bottom, green-blue near the surface.
           COMPUTE OUT-R = 0.004 + 0.035 * HIGH ** 2
           COMPUTE OUT-G = 0.035 + 0.24 * HIGH ** 1.6
           COMPUTE OUT-B = 0.085 + 0.36 * HIGH ** 1.2
      *    Shafts of light, leaning and drifting.
           COMPUTE RAYS = FUNCTION SIN(X * 7 + Y * 2.6
                        + 0.6 * FUNCTION SIN(CLOCK * 0.13))
                        * FUNCTION SIN(X * 3.1 - Y * 1.2
                        + CLOCK * 0.05)
           IF RAYS < 0
               MOVE 0 TO RAYS
           END-IF
           COMPUTE RAYS = RAYS ** 6 * HIGH ** 2.5 * 0.42
      *    Caustics: the surface's ripples, focused.
           COMPUTE RIPPLE = FUNCTION SIN(X * 23 + CLOCK * 0.9
                          + FUNCTION SIN(Y * 17 - CLOCK * 0.7))
                          + FUNCTION SIN(Y * 21 - CLOCK * 0.8
                          + FUNCTION SIN(X * 19 + CLOCK * 0.6))
           COMPUTE RIPPLE = FUNCTION MAX(0, RIPPLE - 1.1) ** 2
                          * (0.08 + 0.3 * HIGH)
           COMPUTE LIGHT = RAYS + RIPPLE
           COMPUTE OUT-R = OUT-R + LIGHT * 0.45
           COMPUTE OUT-G = OUT-G + LIGHT * 0.85
           COMPUTE OUT-B = OUT-B + LIGHT * 0.95
           PERFORM GROW-THE-KELP
           PERFORM LAY-THE-SAND
           GOBACK.

       GROW-THE-KELP.
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > KELP-COUNT
               COMPUTE SWAY = 0.035 * Y * Y * FUNCTION SIN(CLOCK * 0.5
                            + K * 1.7 + Y * 2.2)
               COMPUTE STALK = FUNCTION ABS(X - SWAY
                     - FUNCTION MOD(K * 0.613, 1) * SCREEN-W
                     / SCREEN-H) - 0.011 * (1.2 - Y)
                     - 0.004 * FUNCTION SIN(Y * 60 + K)
               IF STALK < 0 AND Y < 0.25 + FUNCTION MOD(K * 0.37, 0.5)
                   COMPUTE OUT-R = OUT-R * 0.4 + 0.004
                   COMPUTE OUT-G = OUT-G * 0.55 + 0.03
                   COMPUTE OUT-B = OUT-B * 0.5 + 0.02
               END-IF
           END-PERFORM.

       LAY-THE-SAND.
           COMPUTE FLOOR = 0.075 + 0.018 * FUNCTION SIN(X * 3.3)
                         + 0.008 * FUNCTION SIN(X * 11 + 1)
           IF Y < FLOOR
               COMPUTE RIPPLE = 0.5 + 0.5 * FUNCTION SIN(X * 90
                              + 6 * FUNCTION SIN(Y * 40 + X * 4))
               COMPUTE OUT-R = 0.16 + 0.05 * RIPPLE + LIGHT * 0.5
               COMPUTE OUT-G = 0.14 + 0.04 * RIPPLE + LIGHT * 0.6
               COMPUTE OUT-B = 0.13 + 0.03 * RIPPLE + LIGHT * 0.5
               COMPUTE OUT-R = OUT-R * (0.6 + 0.4 * Y / FLOOR)
               COMPUTE OUT-G = OUT-G * (0.6 + 0.4 * Y / FLOOR)
               COMPUTE OUT-B = OUT-B * (0.6 + 0.4 * Y / FLOOR)
           END-IF.
