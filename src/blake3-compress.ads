with BLAKE3;
with Interfaces;

package BLAKE3.Compress is

   pragma Pure;
   pragma SPARK_Mode;

   procedure Compress
     (CV        : BLAKE3.Word_Array_8;
      Block     : BLAKE3.Word_Array_16;
      Counter   : BLAKE3.U64;
      Block_Len : BLAKE3.Word;
      Flags     : BLAKE3.Word;
      Output    : out BLAKE3.Word_Array_16);

   function Chaining_Value
     (CV        : BLAKE3.Word_Array_8;
      Block     : BLAKE3.Word_Array_16;
      Counter   : BLAKE3.U64;
      Block_Len : BLAKE3.Word;
      Flags     : BLAKE3.Word) return BLAKE3.Word_Array_8;

end BLAKE3.Compress;
