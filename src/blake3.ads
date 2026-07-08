with Interfaces;

package BLAKE3 is

   pragma Pure;
   pragma SPARK_Mode;

   use type Interfaces.Unsigned_32;
   use type Interfaces.Unsigned_64;
   use type Interfaces.Unsigned_8;

   subtype Word is Interfaces.Unsigned_32;
   subtype U64  is Interfaces.Unsigned_64;
   subtype U8   is Interfaces.Unsigned_8;

   type Word_Array_8  is array (0 .. 7)  of Word;
   type Word_Array_16 is array (0 .. 15) of Word;
   type Byte_Array    is array (Natural range <>) of U8;
   subtype Byte_Array_4  is Byte_Array (0 .. 3);
   subtype Byte_Array_32 is Byte_Array (0 .. 31);
   subtype Byte_Array_64 is Byte_Array (0 .. 63);

   Block_Bytes : constant := 64;
   Chunk_Bytes : constant := 1024;
   Out_Bytes   : constant := 32;
   Key_Bytes   : constant := 32;

   Max_Chain_Stack : constant := 54;

   --  BLAKE3 caps input at 2**64 bytes, i.e. 2**54 chunks (C2SP spec
   --  section 2.1); Max_Chain_Stack is derived from that cap.  The
   --  hasher contracts enforce the cap explicitly: one hasher may
   --  process at most Max_Total_Chunks complete chunks (the margin
   --  below 2**54 absorbs the chunks of a final Update call).
   Max_Total_Chunks : constant := 2**54 - 2**32;

   IV : constant Word_Array_8 :=
     [16#6A09E667#, 16#BB67AE85#, 16#3C6EF372#, 16#A54FF53A#,
      16#510E527F#, 16#9B05688C#, 16#1F83D9AB#, 16#5BE0CD19#];

   CHUNK_START         : constant Word := 16#01#;
   CHUNK_END           : constant Word := 16#02#;
   PARENT_FLAG         : constant Word := 16#04#;
   ROOT                : constant Word := 16#08#;
   KEYED_HASH_FLAG     : constant Word := 16#10#;
   DERIVE_KEY_CONTEXT  : constant Word := 16#20#;
   DERIVE_KEY_MATERIAL : constant Word := 16#40#;

   subtype Schedule_Index is Natural range 0 .. 15;

   Msg_Schedule : constant array (0 .. 6, 0 .. 15) of Schedule_Index :=
     [[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
      [2, 6, 3, 10, 7, 0, 4, 13, 1, 11, 12, 5, 9, 14, 15, 8],
      [3, 4, 10, 12, 13, 2, 7, 14, 6, 5, 9, 0, 11, 15, 8, 1],
      [10, 7, 12, 9, 14, 3, 13, 15, 4, 0, 11, 2, 5, 8, 1, 6],
      [12, 13, 9, 11, 15, 10, 14, 8, 7, 2, 5, 3, 0, 1, 6, 4],
      [9, 14, 11, 5, 8, 12, 15, 1, 13, 3, 0, 10, 2, 6, 4, 7],
      [11, 15, 5, 0, 1, 9, 8, 6, 14, 10, 2, 12, 3, 4, 7, 13]];

   type Chunk_State_Type is record
      CV                : Word_Array_8;
      Chunk_Counter     : U64;
      Block             : Byte_Array_64;
      Buf_Len           : Natural range 0 .. Block_Bytes;
      Blocks_Compressed : Natural range 0 .. 16;
      Flags             : Word;
   end record;

   type Output_Type is record
      Input_CV    : Word_Array_8;
      Block_Words : Word_Array_16;
      Counter     : U64;
      Out_Len     : Word;
      Flags       : Word;
   end record;

   type Hasher is limited private;

    procedure Hash (Data : Byte_Array; Result : out Byte_Array)
      with Pre => Result'Length >= 1
                  and then Result'Last < Natural'Last
                  and then Data'Last < Natural'Last
                  and then Data'First >= 0;

    procedure Keyed_Hash (Key    : Byte_Array_32;
                           Data   : Byte_Array;
                           Result : out Byte_Array)
      with Pre => Result'Length >= 1
                  and then Result'Last < Natural'Last
                  and then Data'Last < Natural'Last
                  and then Data'First >= 0;

    procedure Derive_Key (Context  : String;
                           Material : Byte_Array;
                           Result   : out Byte_Array)
      with Pre => Result'Length >= 1
                  and then Result'Last < Natural'Last
                  and then Material'Last < Natural'Last
                  and then Material'First >= 0;

   procedure Init (Self : out Hasher)
     with Post => State_Length (Self) = 0
                  and then Stack_Depth (Self) = 0
                  and then Well_Formed (Self)
                  and then Chunks_Processed (Self) = 0;
   procedure Init_Keyed (Self : out Hasher; Key : Byte_Array_32)
     with Post => State_Length (Self) = 0
                  and then Stack_Depth (Self) = 0
                  and then Well_Formed (Self)
                  and then Chunks_Processed (Self) = 0;
   procedure Init_Derive_Key (Self : out Hasher; Context : String)
     with Post => State_Length (Self) = 0
                  and then Stack_Depth (Self) = 0
                  and then Well_Formed (Self)
                  and then Chunks_Processed (Self) = 0;

     procedure Update (Self : in out Hasher; Data : Byte_Array)
       with Pre  => Data'Last < Natural'Last
                    and then Data'First >= 0
                    and then State_Length (Self) <= Chunk_Bytes
                    and then Well_Formed (Self)
                    and then Chunks_Processed (Self) <= Max_Total_Chunks,
            Post => (State_Length (Self) <= Chunk_Bytes
                     and then Well_Formed (Self))
                    and Chunks_Processed (Self)
                          <= Chunks_Processed (Self)'Old
                             + U64 (Data'Length);

   procedure Final (Self : in out Hasher; Result : out Byte_Array)
     with Pre => Result'Length >= 1
                 and then Result'Last < Natural'Last
                 and then State_Length (Self) <= Chunk_Bytes;

   function Chunk_State_Length (CS : Chunk_State_Type) return Natural is
     (Block_Bytes * CS.Blocks_Compressed + CS.Buf_Len);

   function Chunk_State_Start_Flag (CS : Chunk_State_Type) return Word is
     (if CS.Blocks_Compressed = 0 then CHUNK_START else 0);

    function To_Byte_Array (S : String) return Byte_Array
      with Post => To_Byte_Array'Result'Length = S'Length
                   and then To_Byte_Array'Result'First = 0
                   and then To_Byte_Array'Result'Last < Natural'Last;

    function State_Length (Self : Hasher) return Natural;
    pragma Annotate (GNATprove, Inline_For_Proof, State_Length);

    function Stack_Depth (Self : Hasher) return Natural;
    pragma Annotate (GNATprove, Inline_For_Proof, Stack_Depth);

    --  Number of complete chunks folded into the tree so far.
    function Chunks_Processed (Self : Hasher) return U64 with Ghost;
    pragma Annotate (GNATprove, Inline_For_Proof, Chunks_Processed);

    --  Structural invariant of the hasher: the chaining-value stack
    --  holds at most one CV per set bit of the completed-chunk
    --  counter (so its depth can never exceed 54 while the input cap
    --  holds).  Established by Init*, preserved by Update; this is
    --  the machine-checked replacement of the former pragma Assume
    --  in Add_Chunk_CV.
    function Well_Formed (Self : Hasher) return Boolean with Ghost;
    pragma Annotate (GNATprove, Inline_For_Proof, Well_Formed);

private

   pragma SPARK_Mode;

   type CV_Stack_Type is array (0 .. Max_Chain_Stack - 1) of Word_Array_8;

   type Hasher is limited record
      Chunk_State  : Chunk_State_Type;
      Key          : Word_Array_8;
      CV_Stack     : CV_Stack_Type;
      CV_Stack_Len : Natural range 0 .. Max_Chain_Stack;
       Flags        : Word;
    end record;

    function State_Length (Self : Hasher) return Natural is
      (Chunk_State_Length (Self.Chunk_State));

    function Stack_Depth (Self : Hasher) return Natural is
      (Self.CV_Stack_Len);

    --  Ghost bit-counting model backing Well_Formed.  Defined by
    --  recursion on the bit index (not on the value) so that the
    --  "result <= Bits" bound proves by direct induction; the
    --  value-recursion equation Popcount (X) = (X and 1)
    --  + Popcount (X / 2) is recovered as a lemma in the body
    --  (Lemma_Popcount_Step).
    function Popcount_Below (X : U64; Bits : Natural) return Natural is
      (if Bits = 0 then 0
       else Popcount_Below (X, Bits - 1)
            + Natural (Interfaces.Shift_Right (X, Bits - 1) and 1))
    with Ghost,
         Pre  => Bits <= 64,
         Subprogram_Variant => (Decreases => Bits),
         Post => Popcount_Below'Result <= Bits;

    function Popcount (X : U64) return Natural is
      (Popcount_Below (X, 64))
    with Ghost,
         Post => Popcount'Result <= 64;

    function Chunks_Processed (Self : Hasher) return U64 is
      (Self.Chunk_State.Chunk_Counter);

    function Well_Formed (Self : Hasher) return Boolean is
      (Self.CV_Stack_Len
         <= Popcount (Self.Chunk_State.Chunk_Counter));

end BLAKE3;
