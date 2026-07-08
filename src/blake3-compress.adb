with BLAKE3.G;
with Interfaces;

package body BLAKE3.Compress is

   pragma SPARK_Mode;

   use BLAKE3.G;

   use type Interfaces.Unsigned_64;

   procedure Compress
     (CV        : BLAKE3.Word_Array_8;
      Block     : BLAKE3.Word_Array_16;
      Counter   : BLAKE3.U64;
      Block_Len : BLAKE3.Word;
      Flags     : BLAKE3.Word;
      Output    : out BLAKE3.Word_Array_16)
   is
      State : BLAKE3.Word_Array_16 := [others => 0];
   begin
      Output := [others => 0];
      State (0)  := CV (0);
      State (1)  := CV (1);
      State (2)  := CV (2);
      State (3)  := CV (3);
      State (4)  := CV (4);
      State (5)  := CV (5);
      State (6)  := CV (6);
      State (7)  := CV (7);
      State (8)  := BLAKE3.IV (0);
      State (9)  := BLAKE3.IV (1);
      State (10) := BLAKE3.IV (2);
      State (11) := BLAKE3.IV (3);
      State (12) := BLAKE3.Word (Counter and 16#FFFFFFFF#);
      State (13) := BLAKE3.Word (Interfaces.Shift_Right (Counter, 32));
      State (14) := Block_Len;
      State (15) := Flags;

      --  Round 0
      Mix (State, 0, 4, 8, 12,  Block (0),  Block (1));
      Mix (State, 1, 5, 9, 13,  Block (2),  Block (3));
      Mix (State, 2, 6, 10, 14, Block (4),  Block (5));
      Mix (State, 3, 7, 11, 15, Block (6),  Block (7));
      Mix (State, 0, 5, 10, 15, Block (8),  Block (9));
      Mix (State, 1, 6, 11, 12, Block (10), Block (11));
      Mix (State, 2, 7, 8, 13,  Block (12), Block (13));
      Mix (State, 3, 4, 9, 14,  Block (14), Block (15));

      --  Round 1
      Mix (State, 0, 4, 8, 12,  Block (2),  Block (6));
      Mix (State, 1, 5, 9, 13,  Block (3),  Block (10));
      Mix (State, 2, 6, 10, 14, Block (7),  Block (0));
      Mix (State, 3, 7, 11, 15, Block (4),  Block (13));
      Mix (State, 0, 5, 10, 15, Block (1),  Block (11));
      Mix (State, 1, 6, 11, 12, Block (12), Block (5));
      Mix (State, 2, 7, 8, 13,  Block (9),  Block (14));
      Mix (State, 3, 4, 9, 14,  Block (15), Block (8));

      --  Round 2
      Mix (State, 0, 4, 8, 12,  Block (3),  Block (4));
      Mix (State, 1, 5, 9, 13,  Block (10), Block (12));
      Mix (State, 2, 6, 10, 14, Block (13), Block (2));
      Mix (State, 3, 7, 11, 15, Block (7),  Block (14));
      Mix (State, 0, 5, 10, 15, Block (6),  Block (5));
      Mix (State, 1, 6, 11, 12, Block (9),  Block (0));
      Mix (State, 2, 7, 8, 13,  Block (11), Block (15));
      Mix (State, 3, 4, 9, 14,  Block (8),  Block (1));

      --  Round 3
      Mix (State, 0, 4, 8, 12,  Block (10), Block (7));
      Mix (State, 1, 5, 9, 13,  Block (12), Block (9));
      Mix (State, 2, 6, 10, 14, Block (14), Block (3));
      Mix (State, 3, 7, 11, 15, Block (13), Block (15));
      Mix (State, 0, 5, 10, 15, Block (4),  Block (0));
      Mix (State, 1, 6, 11, 12, Block (11), Block (2));
      Mix (State, 2, 7, 8, 13,  Block (5),  Block (8));
      Mix (State, 3, 4, 9, 14,  Block (1),  Block (6));

      --  Round 4
      Mix (State, 0, 4, 8, 12,  Block (12), Block (13));
      Mix (State, 1, 5, 9, 13,  Block (9),  Block (11));
      Mix (State, 2, 6, 10, 14, Block (15), Block (10));
      Mix (State, 3, 7, 11, 15, Block (14), Block (8));
      Mix (State, 0, 5, 10, 15, Block (7),  Block (2));
      Mix (State, 1, 6, 11, 12, Block (5),  Block (3));
      Mix (State, 2, 7, 8, 13,  Block (0),  Block (1));
      Mix (State, 3, 4, 9, 14,  Block (6),  Block (4));

      --  Round 5
      Mix (State, 0, 4, 8, 12,  Block (9),  Block (14));
      Mix (State, 1, 5, 9, 13,  Block (11), Block (5));
      Mix (State, 2, 6, 10, 14, Block (8),  Block (12));
      Mix (State, 3, 7, 11, 15, Block (15), Block (1));
      Mix (State, 0, 5, 10, 15, Block (13), Block (3));
      Mix (State, 1, 6, 11, 12, Block (0),  Block (10));
      Mix (State, 2, 7, 8, 13,  Block (2),  Block (6));
      Mix (State, 3, 4, 9, 14,  Block (4),  Block (7));

      --  Round 6
      Mix (State, 0, 4, 8, 12,  Block (11), Block (15));
      Mix (State, 1, 5, 9, 13,  Block (5),  Block (0));
      Mix (State, 2, 6, 10, 14, Block (1),  Block (9));
      Mix (State, 3, 7, 11, 15, Block (8),  Block (6));
      Mix (State, 0, 5, 10, 15, Block (14), Block (10));
      Mix (State, 1, 6, 11, 12, Block (2),  Block (12));
      Mix (State, 2, 7, 8, 13,  Block (3),  Block (4));
      Mix (State, 3, 4, 9, 14,  Block (7),  Block (13));

      for I in 0 .. 7 loop
         Output (I)     := State (I) xor State (I + 8);
         Output (I + 8) := State (I + 8) xor CV (I);
         pragma Loop_Invariant
           (for all J in 0 .. I =>
              (Output (J) = (State (J) xor State (J + 8)))
              and then
              (Output (J + 8) = (State (J + 8) xor CV (J))));
      end loop;
   end Compress;

   function Chaining_Value
     (CV        : BLAKE3.Word_Array_8;
      Block     : BLAKE3.Word_Array_16;
      Counter   : BLAKE3.U64;
      Block_Len : BLAKE3.Word;
      Flags     : BLAKE3.Word) return BLAKE3.Word_Array_8
   is
      Full : BLAKE3.Word_Array_16;
   begin
      Compress (CV, Block, Counter, Block_Len, Flags, Full);
      return [Full (0), Full (1), Full (2), Full (3),
              Full (4), Full (5), Full (6), Full (7)];
   end Chaining_Value;

end BLAKE3.Compress;
