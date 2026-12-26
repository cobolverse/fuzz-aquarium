       IDENTIFICATION DIVISION.
       PROGRAM-ID. SCALES.
      * Paints one fish on the card FISH placed. The body has a band
      * for each compiler, from tail to head: gcobol, cobol2rust,
      * ferrobol, ourobol. A band wears its compiler's colour when
      * that compiler printed what GnuCOBOL printed, and a mark of
      * what went wrong when it didn't. When all four agree the tail
      * turns gold.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01 U                    COMP-1.
       01 V                    COMP-1.
       01 TAIL-END             COMP-1.
       01 THICK                COMP-1.
       01 EDGE                 COMP-1.
       01 INSIDE               COMP-1.
       01 BAND                 COMP-1.
       01 VERDICT              COMP-1.
       01 SHADE                COMP-1.
       01 SPARKLE              COMP-1.
       01 EYE                  COMP-1.
       01 AGREED               COMP-1.
       01 SICK                 COMP-1.
       01 INK.
          05 INK-R             COMP-1.
          05 INK-G             COMP-1.
          05 INK-B             COMP-1.
          05 INK-A             COMP-1.
       LINKAGE SECTION.
       01 FRAME.
          05 CLOCK             COMP-1.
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
       01 COLOR-OUT.
          05 OUT-R             COMP-1.
          05 OUT-G             COMP-1.
          05 OUT-B             COMP-1.
          05 OUT-A             COMP-1.
       PROCEDURE DIVISION USING FRAME SKIN STRIPES LOOK COLOR-OUT.
       PAINT-THE-FISH.
           MOVE 0 TO OUT-R OUT-G OUT-B OUT-A
           MOVE SKIN-U TO U
      *    The tail end swings, the head holds still.
           COMPUTE TAIL-END = (1 - U) * 0.5
           COMPUTE V = SKIN-V - 0.30 * TAIL-END * TAIL-END
                     * FUNCTION SIN(LOOK-BEND)
           PERFORM COUNT-THE-VOTES
      *    A body that is thickest a little behind the head ...
           COMPUTE THICK = 1 - ((U - 0.12) / 0.78) ** 2
           IF THICK < 0
               MOVE 0 TO THICK
           END-IF
           COMPUTE THICK = 0.62 * FUNCTION SQRT(THICK)
           COMPUTE EDGE = FUNCTION ABS(V) - THICK
           IF U < -0.66 OR U > 0.9
               MOVE 1 TO EDGE
           END-IF
           MOVE 0 TO INSIDE
           IF EDGE < 0
               MOVE 1 TO INSIDE
               PERFORM PAINT-THE-BODY
           ELSE
               PERFORM PAINT-THE-FINS
           END-IF
           IF LOOK-PICKED = 1 AND OUT-A = 0
               PERFORM DRAW-THE-HALO
           END-IF
           IF LOOK-DIM = 1
               COMPUTE OUT-A = OUT-A * 0.16
           END-IF
      *    Deeper fish sit in bluer water.
           COMPUTE SHADE = 0.55 + 0.45 * LOOK-DEPTH
           COMPUTE OUT-R = OUT-R * SHADE
           COMPUTE OUT-G = OUT-G * (0.15 + 0.85 * SHADE)
           COMPUTE OUT-B = OUT-B * (0.35 + 0.65 * SHADE) + 0.05
                         * (1 - SHADE) * OUT-A
           GOBACK.

       COUNT-THE-VOTES.
           MOVE 0 TO AGREED SICK
           IF STRIPE-1 = 0 ADD 1 TO AGREED END-IF
           IF STRIPE-2 = 0 ADD 1 TO AGREED END-IF
           IF STRIPE-3 = 0 ADD 1 TO AGREED END-IF
           IF STRIPE-4 = 0 ADD 1 TO AGREED END-IF
           IF STRIPE-1 = 1 OR 2 OR STRIPE-2 = 1 OR 2
              OR STRIPE-3 = 1 OR 2 OR STRIPE-4 = 1 OR 2
               MOVE 1 TO SICK
           END-IF.

       PAINT-THE-BODY.
      *    Which band this pixel is in, from the tail.
           COMPUTE BAND = FUNCTION INTEGER((U + 0.66) / 0.39)
           IF BAND > 3
               MOVE 3 TO BAND
           END-IF
           EVALUATE BAND
               WHEN 0 MOVE STRIPE-1 TO VERDICT
               WHEN 1 MOVE STRIPE-2 TO VERDICT
               WHEN 2 MOVE STRIPE-3 TO VERDICT
               WHEN OTHER MOVE STRIPE-4 TO VERDICT
           END-EVALUATE
           PERFORM BAND-COLOUR
      *    Lit from above, a soft belly, and scales.
           COMPUTE SHADE = 0.78 + 0.32 * V / (THICK + 0.001)
           COMPUTE SPARKLE = 0.5 + 0.5 * FUNCTION SIN(U * 46)
                           * FUNCTION SIN(V * 46 + U * 23)
           COMPUTE SHADE = SHADE * (0.9 + 0.12 * SPARKLE)
      *    A thin dark seam between bands.
           IF FUNCTION ABS(FUNCTION MOD(U + 0.66, 0.39) - 0.195)
              > 0.182 AND U > -0.5 AND U < 0.5
               COMPUTE SHADE = SHADE * 0.55
           END-IF
           COMPUTE OUT-R = INK-R * SHADE
           COMPUTE OUT-G = INK-G * SHADE
           COMPUTE OUT-B = INK-B * SHADE
           MOVE INK-A TO OUT-A
      *    A soft edge, so the outline isn't jagged.
           IF EDGE > -0.05
               COMPUTE OUT-A = OUT-A * (0 - EDGE) / 0.05
           END-IF
           PERFORM DRAW-THE-EYE.

       BAND-COLOUR.
      *    0 same, 1 DIFF, 2 CRASH, 3 BROKEN, 4 REJECT, 5 skip.
           MOVE 1 TO INK-A
           EVALUATE TRUE
               WHEN VERDICT = 0 AND BAND = 0
                   MOVE 0.31 TO INK-R
                   MOVE 0.62 TO INK-G
                   MOVE 1.00 TO INK-B
               WHEN VERDICT = 0 AND BAND = 1
                   MOVE 1.00 TO INK-R
                   MOVE 0.54 TO INK-G
                   MOVE 0.24 TO INK-B
               WHEN VERDICT = 0 AND BAND = 2
                   MOVE 0.31 TO INK-R
                   MOVE 0.85 TO INK-G
                   MOVE 0.55 TO INK-B
               WHEN VERDICT = 0
                   MOVE 0.78 TO INK-R
                   MOVE 0.49 TO INK-G
                   MOVE 1.00 TO INK-B
               WHEN VERDICT = 1
      *            printed something else: hot red, and it pulses
                   COMPUTE INK-R = 0.85 + 0.15
                                 * FUNCTION SIN(CLOCK * 5)
                   MOVE 0.12 TO INK-G
                   MOVE 0.22 TO INK-B
               WHEN VERDICT = 2
      *            fell over: charcoal with embers
                   COMPUTE INK-R = 0.10 + 0.5 * SPARKLE ** 6
                   MOVE 0.08 TO INK-G
                   MOVE 0.10 TO INK-B
               WHEN VERDICT = 3
                   MOVE 0.62 TO INK-R
                   MOVE 0.46 TO INK-G
                   MOVE 0.16 TO INK-B
               WHEN OTHER
      *            refused it, or nothing to compare: a ghost band
                   MOVE 0.80 TO INK-R
                   MOVE 0.86 TO INK-G
                   MOVE 0.92 TO INK-B
                   MOVE 0.38 TO INK-A
           END-EVALUATE.

       DRAW-THE-EYE.
           COMPUTE EYE = ((U - 0.62) / 0.6) ** 2 + (V - 0.13) ** 2
           IF EYE < 0.0062
               MOVE 0.97 TO OUT-R OUT-G OUT-B
               MOVE 1 TO OUT-A
               IF EYE < 0.0028
                   MOVE 0.02 TO OUT-R OUT-G OUT-B
                   IF SICK = 1
                       MOVE 0.9 TO OUT-R
                   END-IF
               END-IF
           END-IF.

       PAINT-THE-FINS.
      *    The tail fans out behind the body.
           IF U < -0.5 AND U > -1.05
              AND FUNCTION ABS(V) < (-0.42 - U) * 1.25
               PERFORM FIN-COLOUR
               COMPUTE OUT-A = 0.92 - 0.25 * FUNCTION ABS(V)
               IF FUNCTION MOD(V * 14 + 7, 1) < 0.18
                   COMPUTE OUT-A = OUT-A * 0.7
               END-IF
           END-IF
      *    and a fin rides on the back.
           IF U > -0.32 AND U < 0.28 AND V > 0
              AND V < THICK + 0.30 * (0.28 - U) / 0.6
               PERFORM FIN-COLOUR
               MOVE 0.75 TO OUT-A
           END-IF.

       FIN-COLOUR.
           EVALUATE TRUE
               WHEN AGREED = 4
                   MOVE 1.00 TO OUT-R
                   MOVE 0.80 TO OUT-G
                   MOVE 0.26 TO OUT-B
               WHEN SICK = 1
                   MOVE 0.92 TO OUT-R
                   MOVE 0.25 TO OUT-G
                   MOVE 0.30 TO OUT-B
               WHEN OTHER
                   MOVE 0.70 TO OUT-R
                   MOVE 0.76 TO OUT-G
                   MOVE 0.84 TO OUT-B
           END-EVALUATE.

       DRAW-THE-HALO.
      *    A pulsing ring of light around the fish you picked.
           IF EDGE < 0.3 AND U > -0.8 AND U < 1.1
               MOVE 1 TO OUT-R OUT-G
               MOVE 0.8 TO OUT-B
               COMPUTE OUT-A = 0.9 * (1 - EDGE / 0.3)
                   * (0.7 + 0.3 * FUNCTION SIN(CLOCK * 6))
           END-IF.
