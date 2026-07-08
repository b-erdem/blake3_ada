with Interfaces;

package body BLAKE3.Convert is

   pragma SPARK_Mode;

   function Load32_LE (Data : BLAKE3.Byte_Array) return BLAKE3.Word is
     (BLAKE3.Word (Data (Data'First))
      or Interfaces.Shift_Left (BLAKE3.Word (Data (Data'First + 1)), 8)
      or Interfaces.Shift_Left (BLAKE3.Word (Data (Data'First + 2)), 16)
      or Interfaces.Shift_Left (BLAKE3.Word (Data (Data'First + 3)), 24));

   procedure Store32_LE (Value : BLAKE3.Word; Data : in out BLAKE3.Byte_Array) is
   begin
      Data (Data'First)     := BLAKE3.U8 (Value and 16#FF#);
      Data (Data'First + 1) := BLAKE3.U8 (Interfaces.Shift_Right (Value, 8) and 16#FF#);
      Data (Data'First + 2) := BLAKE3.U8 (Interfaces.Shift_Right (Value, 16) and 16#FF#);
      Data (Data'First + 3) := BLAKE3.U8 (Interfaces.Shift_Right (Value, 24) and 16#FF#);
   end Store32_LE;

   function Words_From_Bytes_16 (Data : BLAKE3.Byte_Array_64)
     return BLAKE3.Word_Array_16
   is
      Result : BLAKE3.Word_Array_16 := [others => 0];
   begin
      for I in 0 .. 15 loop
         Result (I) := Load32_LE (Data (I * 4 .. I * 4 + 3));
         pragma Loop_Invariant
           (for all J in 0 .. I =>
              Result (J) = Load32_LE (Data (J * 4 .. J * 4 + 3)));
      end loop;
      return Result;
   end Words_From_Bytes_16;

   function Words_From_Bytes_8 (Data : BLAKE3.Byte_Array_32)
     return BLAKE3.Word_Array_8
   is
      Result : BLAKE3.Word_Array_8 := [others => 0];
   begin
      for I in 0 .. 7 loop
         Result (I) := Load32_LE (Data (I * 4 .. I * 4 + 3));
         pragma Loop_Invariant
           (for all J in 0 .. I =>
              Result (J) = Load32_LE (Data (J * 4 .. J * 4 + 3)));
      end loop;
      return Result;
   end Words_From_Bytes_8;

   function Bytes_From_Words_16 (Words : BLAKE3.Word_Array_16)
     return BLAKE3.Byte_Array_64
   is
      Result : BLAKE3.Byte_Array_64 := [others => 0];
   begin
      for I in 0 .. 15 loop
         Store32_LE (Words (I), Result (I * 4 .. I * 4 + 3));
         pragma Loop_Invariant
           (for all J in 0 .. I =>
              Result (J * 4)     = BLAKE3.U8 (Words (J) and 16#FF#)
              and then Result (J * 4 + 1) = BLAKE3.U8 (Interfaces.Shift_Right (Words (J), 8) and 16#FF#)
              and then Result (J * 4 + 2) = BLAKE3.U8 (Interfaces.Shift_Right (Words (J), 16) and 16#FF#)
              and then Result (J * 4 + 3) = BLAKE3.U8 (Interfaces.Shift_Right (Words (J), 24) and 16#FF#));
      end loop;
      return Result;
   end Bytes_From_Words_16;

   function Bytes_From_Words_8 (Words : BLAKE3.Word_Array_8)
     return BLAKE3.Byte_Array_32
   is
      Result : BLAKE3.Byte_Array_32 := [others => 0];
   begin
      for I in 0 .. 7 loop
         Store32_LE (Words (I), Result (I * 4 .. I * 4 + 3));
         pragma Loop_Invariant
           (for all J in 0 .. I =>
              Result (J * 4)     = BLAKE3.U8 (Words (J) and 16#FF#)
              and then Result (J * 4 + 1) = BLAKE3.U8 (Interfaces.Shift_Right (Words (J), 8) and 16#FF#)
              and then Result (J * 4 + 2) = BLAKE3.U8 (Interfaces.Shift_Right (Words (J), 16) and 16#FF#)
              and then Result (J * 4 + 3) = BLAKE3.U8 (Interfaces.Shift_Right (Words (J), 24) and 16#FF#));
      end loop;
      return Result;
   end Bytes_From_Words_8;

   procedure Store_Word_Trunc (Value : BLAKE3.Word;
                                Data  : in out BLAKE3.Byte_Array;
                                Len   : Natural) is
   begin
      case Len is
         when 1 =>
            Data (Data'First) :=
              BLAKE3.U8 (Value and 16#FF#);
         when 2 =>
            Data (Data'First)     :=
              BLAKE3.U8 (Value and 16#FF#);
            Data (Data'First + 1) :=
              BLAKE3.U8 (Interfaces.Shift_Right (Value, 8) and 16#FF#);
         when 3 =>
            Data (Data'First)     :=
              BLAKE3.U8 (Value and 16#FF#);
            Data (Data'First + 1) :=
              BLAKE3.U8 (Interfaces.Shift_Right (Value, 8) and 16#FF#);
            Data (Data'First + 2) :=
              BLAKE3.U8 (Interfaces.Shift_Right (Value, 16) and 16#FF#);
         when others =>
            Data (Data'First)     :=
              BLAKE3.U8 (Value and 16#FF#);
            Data (Data'First + 1) :=
              BLAKE3.U8 (Interfaces.Shift_Right (Value, 8) and 16#FF#);
            Data (Data'First + 2) :=
              BLAKE3.U8 (Interfaces.Shift_Right (Value, 16) and 16#FF#);
            Data (Data'First + 3) :=
              BLAKE3.U8 (Interfaces.Shift_Right (Value, 24) and 16#FF#);
      end case;
   end Store_Word_Trunc;

end BLAKE3.Convert;
