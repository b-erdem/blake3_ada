package body BLAKE3.G is

   pragma SPARK_Mode;

   procedure Mix
     (State      : in out BLAKE3.Word_Array_16;
      A, B, C, D : Natural;
      MX, MY     : BLAKE3.Word)
   is
   begin
      State (A) := State (A) + State (B) + MX;
      State (D) := Rotate_Right_32 (State (D) xor State (A), 16);
      State (C) := State (C) + State (D);
      State (B) := Rotate_Right_32 (State (B) xor State (C), 12);
      State (A) := State (A) + State (B) + MY;
      State (D) := Rotate_Right_32 (State (D) xor State (A), 8);
      State (C) := State (C) + State (D);
      State (B) := Rotate_Right_32 (State (B) xor State (C), 7);
   end Mix;

end BLAKE3.G;
