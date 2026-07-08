with Interfaces;

package BLAKE3.G is

   pragma Pure;
   pragma SPARK_Mode;

   use type Interfaces.Unsigned_32;

   function Rotate_Right_32 (Value : BLAKE3.Word; Amount : Natural)
     return BLAKE3.Word is
     (Interfaces.Shift_Right (Value, Amount)
      or Interfaces.Shift_Left (Value, 32 - Amount))
     with Pre => Amount > 0 and Amount < 32;

   procedure Mix
     (State      : in out BLAKE3.Word_Array_16;
      A, B, C, D : Natural;
      MX, MY     : BLAKE3.Word)
     with Pre => A in 0 .. 15 and B in 0 .. 15
                 and C in 0 .. 15 and D in 0 .. 15;

end BLAKE3.G;
