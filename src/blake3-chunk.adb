with BLAKE3.Compress;
with BLAKE3.Convert;

package body BLAKE3.Chunk is

   pragma SPARK_Mode;

   procedure Chunk_State_Init
     (State         : out Chunk_State_Type;
      Key           : Word_Array_8;
      Chunk_Counter : U64;
      Flags         : Word)
   is
   begin
      State.CV := Key;
      State.Chunk_Counter := Chunk_Counter;
      State.Block := [others => 0];
      State.Buf_Len := 0;
      State.Blocks_Compressed := 0;
      State.Flags := Flags;
   end Chunk_State_Init;

   procedure Chunk_State_Update
     (State : in out Chunk_State_Type;
      Data  : Byte_Array)
   is
      Pos      : Natural := Data'First;
      Init_Len : constant Natural := Chunk_State_Length (State);
   begin
      while Pos <= Data'Last loop
         pragma Loop_Invariant (Pos >= Data'First);
         pragma Loop_Invariant (Pos <= Data'Last);
         pragma Loop_Invariant (State.Blocks_Compressed <= 16);
         pragma Loop_Invariant (State.Buf_Len <= Block_Bytes);
         pragma Loop_Invariant
           (Chunk_State_Length (State) + (Data'Last - Pos + 1)
            = Init_Len + Data'Length);

         if State.Buf_Len = Block_Bytes then
            pragma Assert
              (Chunk_State_Length (State) <= Chunk_Bytes);
            pragma Assert
              (Block_Bytes * State.Blocks_Compressed + Block_Bytes
               <= Chunk_Bytes);
            pragma Assert (State.Blocks_Compressed < 16);
            declare
               BW : constant Word_Array_16 :=
                 Convert.Words_From_Bytes_16 (State.Block);
            begin
               State.CV := Compress.Chaining_Value
                 (State.CV, BW, State.Chunk_Counter,
                  Word (Block_Bytes),
                  State.Flags or Chunk_State_Start_Flag (State));
               State.Blocks_Compressed := State.Blocks_Compressed + 1;
               State.Block := [others => 0];
               State.Buf_Len := 0;
            end;
         end if;

         declare
            Want : constant Natural := Block_Bytes - State.Buf_Len;
            Take : constant Natural :=
              Natural'Min (Data'Last - Pos + 1, Want);
         begin
            for I in 0 .. Take - 1 loop
               State.Block (State.Buf_Len + I) := Data (Pos + I);
               pragma Loop_Invariant
                 (for all J in 0 .. I =>
                    State.Block (State.Buf_Len + J) = Data (Pos + J));
            end loop;
            State.Buf_Len := State.Buf_Len + Take;
            Pos := Pos + Take;
         end;
      end loop;
   end Chunk_State_Update;

   function Chunk_State_Output (State : Chunk_State_Type)
     return Output_Type
   is
      BW : Word_Array_16;
   begin
      BW := Convert.Words_From_Bytes_16 (State.Block);
      return (Input_CV    => State.CV,
              Block_Words => BW,
              Counter     => State.Chunk_Counter,
              Out_Len     => Word (State.Buf_Len),
              Flags       => State.Flags
                             or Chunk_State_Start_Flag (State)
                             or CHUNK_END);
   end Chunk_State_Output;

end BLAKE3.Chunk;
