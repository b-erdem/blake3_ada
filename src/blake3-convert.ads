with BLAKE3;
with Interfaces;

package BLAKE3.Convert is

   pragma Pure;
   pragma SPARK_Mode;

   use type BLAKE3.Word;
   use type BLAKE3.U8;

   function Load32_LE (Data : BLAKE3.Byte_Array) return BLAKE3.Word
     with Pre => Data'Length >= 4;

   procedure Store32_LE (Value : BLAKE3.Word; Data : in out BLAKE3.Byte_Array)
     with Pre  => Data'Length >= 4,
          Post => Data (Data'First)     = BLAKE3.U8 (Value and 16#FF#)
                  and then Data (Data'First + 1) = BLAKE3.U8 (Interfaces.Shift_Right (Value, 8) and 16#FF#)
                  and then Data (Data'First + 2) = BLAKE3.U8 (Interfaces.Shift_Right (Value, 16) and 16#FF#)
                  and then Data (Data'First + 3) = BLAKE3.U8 (Interfaces.Shift_Right (Value, 24) and 16#FF#);

   function Words_From_Bytes_16 (Data : BLAKE3.Byte_Array_64)
     return BLAKE3.Word_Array_16;

   function Words_From_Bytes_8 (Data : BLAKE3.Byte_Array_32)
     return BLAKE3.Word_Array_8;

   function Bytes_From_Words_16 (Words : BLAKE3.Word_Array_16)
     return BLAKE3.Byte_Array_64;

   function Bytes_From_Words_8 (Words : BLAKE3.Word_Array_8)
     return BLAKE3.Byte_Array_32;

   procedure Store_Word_Trunc (Value : BLAKE3.Word;
                               Data  : in out BLAKE3.Byte_Array;
                               Len   : Natural)
     with Pre  => Len in 1 .. 4
                  and then Data'Last < Natural'Last
                  and then Data'Length >= Len,
          Post => (for all J in 0 .. Len - 1 =>
                     Data (Data'First + J) =
                       BLAKE3.U8 (Interfaces.Shift_Right (Value, J * 8) and 16#FF#));

end BLAKE3.Convert;
