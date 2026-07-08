package BLAKE3.Chunk is

   pragma Pure;
   pragma SPARK_Mode;

   procedure Chunk_State_Init
     (State         : out Chunk_State_Type;
      Key           : Word_Array_8;
      Chunk_Counter : U64;
      Flags         : Word)
     with Post => Chunk_State_Length (State) = 0
                  and then State.Chunk_Counter = Chunk_Counter
                  and then State.Flags = Flags;

   procedure Chunk_State_Update
     (State : in out Chunk_State_Type;
      Data  : Byte_Array)
     with Pre => Data'First >= 0
                 and then Data'Last < Natural'Last
                 and then Chunk_State_Length (State) < Chunk_Bytes
                 and then Data'Length <= Chunk_Bytes - Chunk_State_Length (State),
          Post => Chunk_State_Length (State) =
                    Chunk_State_Length (State)'Old + Data'Length
                  and then State.Chunk_Counter = State.Chunk_Counter'Old
                  and then State.Flags = State.Flags'Old;

   function Chunk_State_Output (State : Chunk_State_Type)
     return Output_Type
     with Pre => Chunk_State_Length (State) <= Chunk_Bytes;

end BLAKE3.Chunk;
