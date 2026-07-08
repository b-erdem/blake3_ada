with Interfaces;
with BLAKE3.Convert;
with BLAKE3.Compress;
with BLAKE3.Chunk;
with BLAKE3.Tree;

package body BLAKE3 is

   pragma SPARK_Mode;

   procedure Init_Internal
     (Self  : out Hasher;
      Key   : Word_Array_8;
      Flags : Word)
   is
   begin
      Chunk.Chunk_State_Init
        (Self.Chunk_State, Key, 0, Flags);
      Self.Key := Key;
      Self.CV_Stack := [others => [others => 0]];
      Self.CV_Stack_Len := 0;
      Self.Flags := Flags;
   end Init_Internal;

   ------------------------------------------------------------------
   --  Popcount lemma kit (ghost).  Everything below is proof-only.
   ------------------------------------------------------------------

   --  One value-recursion step of the bit-index-defined Popcount_Below:
   --  counting Bits low bits of X = (X and 1) + counting Bits-1 low
   --  bits of X/2.
   procedure Lemma_PB_Step (X : U64; Bits : Natural)
     with Ghost,
          Pre  => Bits in 1 .. 64,
          Post => Popcount_Below (X, Bits)
                  = Natural (X and 1)
                    + Popcount_Below
                        (Interfaces.Shift_Right (X, 1), Bits - 1),
          Subprogram_Variant => (Decreases => Bits)
   is
   begin
      if Bits > 1 then
         Lemma_PB_Step (X, Bits - 1);
         pragma Assert
           (Interfaces.Shift_Right (Interfaces.Shift_Right (X, 1),
                                    Bits - 2)
            = Interfaces.Shift_Right (X, Bits - 1));
      end if;
   end Lemma_PB_Step;

   --  Popcount satisfies the usual value recursion.
   procedure Lemma_Popcount_Step (X : U64)
     with Ghost,
          Post => Popcount (X)
                  = Natural (X and 1)
                    + Popcount (Interfaces.Shift_Right (X, 1))
   is
   begin
      Lemma_PB_Step (X, 64);
      --  bit 63 of X/2 is zero, so counting 64 bits of X/2 equals
      --  counting 63 bits of it.
      pragma Assert
        ((Interfaces.Shift_Right (Interfaces.Shift_Right (X, 1), 63)
          and 1) = 0);
   end Lemma_Popcount_Step;

   --  Bits at positions >= K of X are zero, so counting stops at K.
   procedure Lemma_PB_Const (X : U64; K, B : Natural)
     with Ghost,
          Pre  => K <= B and then B <= 64
                  and then Interfaces.Shift_Right (X, K) = 0,
          Post => Popcount_Below (X, B) = Popcount_Below (X, K),
          Subprogram_Variant => (Decreases => B)
   is
   begin
      if B > K then
         Lemma_PB_Const (X, K, B - 1);
         pragma Assert
           (Interfaces.Shift_Right (X, B - 1)
            = Interfaces.Shift_Right
                (Interfaces.Shift_Right (X, K), B - 1 - K));
      end if;
   end Lemma_PB_Const;

   --  X < 2**K  ==>  Popcount (X) <= K.
   procedure Lemma_Popcount_Bound (X : U64; K : Natural)
     with Ghost,
          Pre  => K <= 64
                  and then Interfaces.Shift_Right (X, K) = 0,
          Post => Popcount (X) <= K
   is
   begin
      Lemma_PB_Const (X, K, 64);
   end Lemma_Popcount_Bound;

   --  X >= 1  ==>  Popcount (X) >= 1.
   procedure Lemma_Popcount_Pos (X : U64)
     with Ghost,
          Pre  => X >= 1,
          Post => Popcount (X) >= 1,
          Subprogram_Variant => (Decreases => X)
   is
   begin
      Lemma_Popcount_Step (X);
      if (X and 1) = 0 then
         Lemma_Popcount_Pos (Interfaces.Shift_Right (X, 1));
      end if;
   end Lemma_Popcount_Pos;

   function Output_CV (O : Output_Type) return Word_Array_8 is
     (Compress.Chaining_Value
        (O.Input_CV, O.Block_Words, O.Counter, O.Out_Len, O.Flags));

   procedure Output_Root_Bytes
     (O      : Output_Type;
      Result : out Byte_Array)
   is
      Pos     : Natural := Result'First;
      Counter : U64 := 0;
   begin
      Result := [others => 0];
      while Pos <= Result'Last loop
         pragma Loop_Invariant (Pos >= Result'First);
         pragma Loop_Invariant (Pos <= Result'Last);
         pragma Loop_Invariant (Counter >= 0);
         pragma Loop_Invariant
           (for all J in Result'First .. Pos - 1 =>
              Result (J) /= 0 or else Result (J) = 0);
         declare
            Words : Word_Array_16;
            WI    : Natural := 0;
         begin
            Compress.Compress
              (O.Input_CV, O.Block_Words,
               Counter, O.Out_Len,
               O.Flags or ROOT,
               Words);
            while WI <= 15 and then Pos <= Result'Last loop
               pragma Loop_Invariant (WI >= 0 and then WI <= 15);
               pragma Loop_Invariant (Pos >= Result'First);
               pragma Loop_Invariant (Pos <= Result'Last);
               declare
                  Remaining : constant Natural := Result'Last - Pos + 1;
               begin
                  if Remaining >= 4 then
                     Convert.Store32_LE
                       (Words (WI), Result (Pos .. Pos + 3));
                     Pos := Pos + 4;
                  else
                     Convert.Store_Word_Trunc
                       (Words (WI), Result (Pos .. Result'Last),
                        Remaining);
                     Pos := Result'Last + 1;
                  end if;
               end;
               WI := WI + 1;
            end loop;
            Counter := Counter + 1;
         end;
      end loop;
   end Output_Root_Bytes;

   procedure Push_Stack (Self : in out Hasher; CV : Word_Array_8)
     with Pre  => Self.CV_Stack_Len < Max_Chain_Stack,
          Post => Self.CV_Stack_Len = Self.CV_Stack_Len'Old + 1
                  and then Self.Chunk_State = Self.Chunk_State'Old
                  and then Self.Key = Self.Key'Old
                  and then Self.Flags = Self.Flags'Old
   is
   begin
      Self.CV_Stack (Self.CV_Stack_Len) := CV;
      Self.CV_Stack_Len := Self.CV_Stack_Len + 1;
   end Push_Stack;

   procedure Pop_Stack (Self : in out Hasher; CV : out Word_Array_8)
     with Pre  => Self.CV_Stack_Len > 0,
          Post => Self.CV_Stack_Len = Self.CV_Stack_Len'Old - 1
                  and then Self.Chunk_State = Self.Chunk_State'Old
                  and then Self.Key = Self.Key'Old
                  and then Self.Flags = Self.Flags'Old
   is
   begin
      Self.CV_Stack_Len := Self.CV_Stack_Len - 1;
      CV := Self.CV_Stack (Self.CV_Stack_Len);
   end Pop_Stack;

   --  Fold a finished chunk's CV into the binary tree.  The merge
   --  loop pops one stacked CV per trailing zero bit of Total_Chunks;
   --  the popcount invariants below discharge what used to be a
   --  pragma Assume: after the loop the stack holds at most
   --  Popcount (Total_Chunks) - 1 entries, which is < Max_Chain_Stack
   --  because the chunk counter is capped below 2**54.
   procedure Add_Chunk_CV
     (Self         : in out Hasher;
      New_CV       : Word_Array_8;
      Total_Chunks : U64)
     with Pre  => Total_Chunks >= 1
                  and then Total_Chunks < 2**54
                  and then Self.CV_Stack_Len
                             <= Popcount (Total_Chunks - 1),
          Post => Self.CV_Stack_Len <= Popcount (Total_Chunks)
                  and then Self.Chunk_State = Self.Chunk_State'Old
                  and then Self.Key = Self.Key'Old
                  and then Self.Flags = Self.Flags'Old
   is
      CV    : Word_Array_8 := New_CV;
      Count : U64 := Total_Chunks;
   begin
      while (Count and 1) = 0 and then Self.CV_Stack_Len > 0 loop
         pragma Loop_Variant (Decreases => Self.CV_Stack_Len);
         pragma Loop_Invariant (Count >= 1);
         pragma Loop_Invariant
           (Self.CV_Stack_Len <= Popcount (Count - 1));
         pragma Loop_Invariant
           (Popcount (Count) = Popcount (Total_Chunks));
         pragma Loop_Invariant
           (Self.Chunk_State = Self.Chunk_State'Loop_Entry);
         pragma Loop_Invariant (Self.Key = Self.Key'Loop_Entry);
         pragma Loop_Invariant (Self.Flags = Self.Flags'Loop_Entry);
         --  Count is even here, so one value-recursion step relates
         --  the popcounts before and after the shift:
         --    Popcount (Count)     = Popcount (Count / 2)
         --    Popcount (Count - 1) = 1 + Popcount (Count / 2 - 1)
         Lemma_Popcount_Step (Count);
         Lemma_Popcount_Step (Count - 1);
         pragma Assert
           (Interfaces.Shift_Right (Count - 1, 1)
            = Interfaces.Shift_Right (Count, 1) - 1);
         declare
            Left_CV : Word_Array_8;
         begin
            Pop_Stack (Self, Left_CV);
            CV := Tree.Parent_CV (Left_CV, CV, Self.Key, Self.Flags);
         end;
         Count := Interfaces.Shift_Right (Count, 1);
      end loop;
      --  Exit: Count is odd, or the stack is empty.  Either way the
      --  stack holds at most Popcount (Total_Chunks) - 1 <= 53 CVs.
      Lemma_Popcount_Bound (Total_Chunks, 54);
      Lemma_Popcount_Pos (Total_Chunks);
      Lemma_Popcount_Step (Count);
      Lemma_Popcount_Step (Count - 1);
      pragma Assert
        (if (Count and 1) /= 0 then
            Interfaces.Shift_Right (Count - 1, 1)
              = Interfaces.Shift_Right (Count, 1));
      pragma Assert (Self.CV_Stack_Len < Max_Chain_Stack);
      Push_Stack (Self, CV);
   end Add_Chunk_CV;

   function To_Byte_Array (S : String) return Byte_Array is
      Result : Byte_Array (0 .. S'Length - 1) := [others => 0];
   begin
      for I in S'Range loop
         Result (I - S'First) := U8 (Character'Pos (S (I)));
         pragma Loop_Invariant
           (for all J in S'First .. I =>
              Result (J - S'First) = U8 (Character'Pos (S (J))));
      end loop;
      return Result;
   end To_Byte_Array;

   procedure Hash (Data : Byte_Array; Result : out Byte_Array) is
      H : Hasher;
   begin
      Init (H);
      Update (H, Data);
      Final (H, Result);
   end Hash;

   procedure Keyed_Hash (Key    : Byte_Array_32;
                          Data   : Byte_Array;
                          Result : out Byte_Array) is
      H : Hasher;
   begin
      Init_Keyed (H, Key);
      Update (H, Data);
      Final (H, Result);
   end Keyed_Hash;

   procedure Derive_Key (Context  : String;
                          Material : Byte_Array;
                          Result   : out Byte_Array) is
      H : Hasher;
   begin
      Init_Derive_Key (H, Context);
      Update (H, Material);
      Final (H, Result);
   end Derive_Key;

   procedure Init (Self : out Hasher) is
   begin
      Init_Internal (Self, IV, 0);
   end Init;

   procedure Init_Keyed (Self : out Hasher; Key : Byte_Array_32) is
      KW : constant Word_Array_8 := Convert.Words_From_Bytes_8 (Key);
   begin
      Init_Internal (Self, KW, KEYED_HASH_FLAG);
   end Init_Keyed;

   procedure Init_Derive_Key (Self : out Hasher; Context : String) is
      Temp       : Hasher;
      Ctx_Key    : Byte_Array_32;
      Ctx_Words  : Word_Array_8;
      Ctx_Bytes  : constant Byte_Array := To_Byte_Array (Context);
   begin
      Init_Internal (Temp, IV, DERIVE_KEY_CONTEXT);
      Update (Temp, Ctx_Bytes);
      Final (Temp, Ctx_Key);
      Ctx_Words := Convert.Words_From_Bytes_8 (Ctx_Key);
      Init_Internal (Self, Ctx_Words, DERIVE_KEY_MATERIAL);
   end Init_Derive_Key;

   procedure Update (Self : in out Hasher; Data : Byte_Array) is
      Pos : Natural := Data'First;
   begin
      while Pos <= Data'Last loop
         pragma Loop_Invariant (Pos >= Data'First);
         pragma Loop_Invariant (Pos <= Data'Last);
         pragma Loop_Invariant
           (Chunk_State_Length (Self.Chunk_State) <= Chunk_Bytes);
         --  Structural invariant (backs Well_Formed) plus the input
         --  cap: at most one chunk completes per consumed byte, so
         --  the counter stays below 2**54 given the precondition.
         pragma Loop_Invariant
           (Self.CV_Stack_Len
              <= Popcount (Self.Chunk_State.Chunk_Counter));
         pragma Loop_Invariant
           (Self.Chunk_State.Chunk_Counter
              >= Self.Chunk_State.Chunk_Counter'Loop_Entry);
         pragma Loop_Invariant
           (Self.Chunk_State.Chunk_Counter
              - Self.Chunk_State.Chunk_Counter'Loop_Entry
              <= U64'(2**31)
            and then
              Natural (Self.Chunk_State.Chunk_Counter
                       - Self.Chunk_State.Chunk_Counter'Loop_Entry)
              <= Pos - Data'First);

         if Chunk_State_Length (Self.Chunk_State) = Chunk_Bytes then
            declare
               Chunk_CV : constant Word_Array_8 :=
                 Output_CV (Chunk.Chunk_State_Output (Self.Chunk_State));
               Total    : constant U64 :=
                 Self.Chunk_State.Chunk_Counter + 1;
            begin
               Add_Chunk_CV (Self, Chunk_CV, Total);
               Chunk.Chunk_State_Init
                 (Self.Chunk_State, Self.Key, Total, Self.Flags);
            end;
         end if;

         pragma Assert
           (Chunk_State_Length (Self.Chunk_State) < Chunk_Bytes);

         declare
            Want : constant Natural :=
              Chunk_Bytes - Chunk_State_Length (Self.Chunk_State);
            Take : constant Natural :=
              Natural'Min (Data'Last - Pos + 1, Want);
         begin
            pragma Assert (Take >= 1);
            Chunk.Chunk_State_Update
              (Self.Chunk_State, Data (Pos .. Pos + Take - 1));
            Pos := Pos + Take;
         end;
      end loop;
   end Update;

   procedure Final (Self : in out Hasher; Result : out Byte_Array) is
      O     : Output_Type;
      Depth : Natural := Self.CV_Stack_Len;
   begin
      O := Chunk.Chunk_State_Output (Self.Chunk_State);
      while Depth > 0 loop
         pragma Loop_Invariant (Depth >= 0);
         pragma Loop_Invariant (Depth <= Self.CV_Stack_Len);
         Depth := Depth - 1;
         O := Tree.Parent_Output
           (Self.CV_Stack (Depth),
            Output_CV (O),
            Self.Key,
            Self.Flags);
      end loop;
      Output_Root_Bytes (O, Result);
   end Final;

end BLAKE3;
