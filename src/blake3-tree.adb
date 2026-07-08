with BLAKE3.Compress;

package body BLAKE3.Tree is

   pragma SPARK_Mode;

   function Parent_Output
     (Left_Child_CV  : Word_Array_8;
      Right_Child_CV : Word_Array_8;
      Key            : Word_Array_8;
      Flags          : Word) return Output_Type
   is
      BW : Word_Array_16 := [others => 0];
   begin
      for I in 0 .. 7 loop
         BW (I) := Left_Child_CV (I);
         BW (I + 8) := Right_Child_CV (I);
         pragma Loop_Invariant
           (BW (I) = Left_Child_CV (I)
            and then BW (I + 8) = Right_Child_CV (I));
      end loop;
      return (Input_CV    => Key,
              Block_Words => BW,
              Counter     => 0,
              Out_Len     => Word (Block_Bytes),
              Flags       => PARENT_FLAG or Flags);
   end Parent_Output;

   function Parent_CV
     (Left_Child_CV  : Word_Array_8;
      Right_Child_CV : Word_Array_8;
      Key            : Word_Array_8;
      Flags          : Word) return Word_Array_8
   is
      O : constant Output_Type :=
        Parent_Output (Left_Child_CV, Right_Child_CV, Key, Flags);
   begin
      return Compress.Chaining_Value
        (O.Input_CV, O.Block_Words, O.Counter, O.Out_Len, O.Flags);
   end Parent_CV;

end BLAKE3.Tree;
