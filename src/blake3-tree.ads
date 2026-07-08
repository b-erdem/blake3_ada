package BLAKE3.Tree is

   pragma Pure;
   pragma SPARK_Mode;

   function Parent_Output
     (Left_Child_CV  : Word_Array_8;
      Right_Child_CV : Word_Array_8;
      Key            : Word_Array_8;
      Flags          : Word) return Output_Type;

   function Parent_CV
     (Left_Child_CV  : Word_Array_8;
      Right_Child_CV : Word_Array_8;
      Key            : Word_Array_8;
      Flags          : Word) return Word_Array_8;

end BLAKE3.Tree;
