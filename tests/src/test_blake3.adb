with BLAKE3;
with Interfaces;
with Ada.Command_Line;
with Ada.Text_IO; use Ada.Text_IO;

procedure Test_Blake3 is

   use type Interfaces.Unsigned_8;

   Hex_Chars : constant array (0 .. 15) of Character :=
     "0123456789abcdef";

   function To_Hex (Data : BLAKE3.Byte_Array) return String is
      Result : String (1 .. Data'Length * 2);
      Pos    : Positive := 1;
   begin
      for I in Data'Range loop
         Result (Pos)     := Hex_Chars (Natural (Interfaces.Shift_Right (Data (I), 4)));
         Result (Pos + 1) := Hex_Chars (Natural (Data (I) and 16#0F#));
         Pos := Pos + 2;
      end loop;
      return Result;
   end To_Hex;

   procedure Check (Label : String; Got, Expected : String) is
   begin
      if Got = Expected then
         Put_Line ("PASS: " & Label);
      else
         Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
         Put_Line ("FAIL: " & Label);
         Put_Line ("  expected: " & Expected);
         Put_Line ("  got:      " & Got);
      end if;
   end Check;

   function Make_Input (Len : Natural) return BLAKE3.Byte_Array is
      Result : BLAKE3.Byte_Array (0 .. Len - 1);
   begin
      for I in 0 .. Len - 1 loop
         Result (I) := BLAKE3.U8 (I mod 251);
      end loop;
      return Result;
   end Make_Input;

   Test_Key_Str : constant String :=
     "whats the Elvish word for friend";
   Test_Context_Str : constant String :=
     "BLAKE3 2019-12-27 16:29:52 test vectors context";

   Test_Key : BLAKE3.Byte_Array_32;
   Hash_32  : BLAKE3.Byte_Array_32;

begin
   for I in Test_Key_Str'Range loop
      Test_Key (I - Test_Key_Str'First) :=
        BLAKE3.U8 (Character'Pos (Test_Key_Str (I)));
   end loop;

   Put_Line ("=== BLAKE3 Test Suite ===");
   New_Line;

   declare
      Empty : BLAKE3.Byte_Array (0 .. -1);
   begin
      BLAKE3.Hash (Empty, Hash_32);
      Check ("hash(0 bytes)",
             To_Hex (Hash_32),
             "af1349b9f5f9a1a6a0404dea36dcc949"
             & "9bcb25c9adc112b7cc9a93cae41f3262");
   end;

   declare
      Input : constant BLAKE3.Byte_Array := Make_Input (1);
   begin
      BLAKE3.Hash (Input, Hash_32);
      Check ("hash(1 byte)",
             To_Hex (Hash_32),
             "2d3adedff11b61f14c886e35afa03673"
             & "6dcd87a74d27b5c1510225d0f592e213");
   end;

   declare
      Input : constant BLAKE3.Byte_Array := Make_Input (1023);
   begin
      BLAKE3.Hash (Input, Hash_32);
      Check ("hash(1023 bytes)",
             To_Hex (Hash_32),
             "10108970eeda3eb932baac1428c7a216"
             & "3b0e924c9a9e25b35bba72b28f70bd11");
   end;

   declare
      Input : constant BLAKE3.Byte_Array := Make_Input (1024);
   begin
      BLAKE3.Hash (Input, Hash_32);
      Check ("hash(1024 bytes)",
             To_Hex (Hash_32),
             "42214739f095a406f3fc83deb889744a"
             & "c00df831c10daa55189b5d121c855af7");
   end;

   declare
      Input : constant BLAKE3.Byte_Array := Make_Input (1025);
   begin
      BLAKE3.Hash (Input, Hash_32);
      Check ("hash(1025 bytes)",
             To_Hex (Hash_32),
             "d00278ae47eb27b34faecf67b4fe263f"
             & "82d5412916c1ffd97c8cb7fb814b8444");
   end;

   declare
      Input : constant BLAKE3.Byte_Array := Make_Input (2048);
   begin
      BLAKE3.Hash (Input, Hash_32);
      Check ("hash(2048 bytes)",
             To_Hex (Hash_32),
             "e776b6028c7cd22a4d0ba182a8bf6220"
             & "5d2ef576467e838ed6f2529b85fba24a");
   end;

   declare
      Input : constant BLAKE3.Byte_Array := Make_Input (2049);
   begin
      BLAKE3.Hash (Input, Hash_32);
      Check ("hash(2049 bytes)",
             To_Hex (Hash_32),
             "5f4d72f40d7a5f82b15ca2b2e44b1de3"
             & "c2ef86c426c95c1af0b6879522563030");
   end;

   declare
      Input : constant BLAKE3.Byte_Array := Make_Input (3072);
   begin
      BLAKE3.Hash (Input, Hash_32);
      Check ("hash(3072 bytes)",
             To_Hex (Hash_32),
             "b98cb0ff3623be03326b373de6b90952"
             & "18513e64f1ee2edd2525c7ad1e5cffd2");
   end;

   declare
      Input : constant BLAKE3.Byte_Array := Make_Input (4096);
   begin
      BLAKE3.Hash (Input, Hash_32);
      Check ("hash(4096 bytes)",
             To_Hex (Hash_32),
             "015094013f57a5277b59d8475c050104"
             & "2c0b642e531b0a1c8f58d2163229e969");
   end;

   declare
      Input : constant BLAKE3.Byte_Array := Make_Input (8192);
   begin
      BLAKE3.Hash (Input, Hash_32);
      Check ("hash(8192 bytes)",
             To_Hex (Hash_32),
             "aae792484c8efe4f19e2ca7d371d8c46"
             & "7ffb10748d8a5a1ae579948f718a2a63");
   end;

   New_Line;
   Put_Line ("--- Keyed Hash Tests ---");
   New_Line;

   declare
      Empty : BLAKE3.Byte_Array (0 .. -1);
   begin
      BLAKE3.Keyed_Hash (Test_Key, Empty, Hash_32);
      Check ("keyed_hash(0 bytes)",
             To_Hex (Hash_32),
             "92b2b75604ed3c761f9d6f62392c8a92"
             & "27ad0ea3f09573e783f1498a4ed60d26");
   end;

   declare
      Input : constant BLAKE3.Byte_Array := Make_Input (1);
   begin
      BLAKE3.Keyed_Hash (Test_Key, Input, Hash_32);
      Check ("keyed_hash(1 byte)",
             To_Hex (Hash_32),
             "6d7878dfff2f485635d39013278ae14f"
             & "1454b8c0a3a2d34bc1ab38228a80c95b");
   end;

   declare
      Input : constant BLAKE3.Byte_Array := Make_Input (1024);
   begin
      BLAKE3.Keyed_Hash (Test_Key, Input, Hash_32);
      Check ("keyed_hash(1024 bytes)",
             To_Hex (Hash_32),
             "75c46f6f3d9eb4f55ecaaee480db732e"
             & "6c2105546f1e675003687c31719c7ba4");
   end;

   New_Line;
   Put_Line ("--- Derive Key Tests ---");
   New_Line;

   declare
      Empty : BLAKE3.Byte_Array (0 .. -1);
   begin
      BLAKE3.Derive_Key (Test_Context_Str, Empty, Hash_32);
      Check ("derive_key(0 bytes)",
             To_Hex (Hash_32),
             "2cc39783c223154fea8dfb7c1b1660f2"
             & "ac2dcbd1c1de8277b0b0dd39b7e50d7d");
   end;

   declare
      Input : constant BLAKE3.Byte_Array := Make_Input (1);
   begin
      BLAKE3.Derive_Key (Test_Context_Str, Input, Hash_32);
      Check ("derive_key(1 byte)",
             To_Hex (Hash_32),
             "b3e2e340a117a499c6cf2398a19ee0d2"
             & "9cca2bb7404c73063382693bf66cb06c");
   end;

   New_Line;
   Put_Line ("--- Extended Output Tests ---");
   New_Line;

   declare
      Empty : BLAKE3.Byte_Array (0 .. -1);
      Ext   : BLAKE3.Byte_Array (0 .. 130);
   begin
      BLAKE3.Hash (Empty, Ext);
      Check ("hash(0) extended [0..31]",
             To_Hex (Ext (0 .. 31)),
             "af1349b9f5f9a1a6a0404dea36dcc949"
             & "9bcb25c9adc112b7cc9a93cae41f3262");
      Check ("hash(0) extended [32..63]",
             To_Hex (Ext (32 .. 63)),
             "e00f03e7b69af26b7faaf09fcd333050"
             & "338ddfe085b8cc869ca98b206c08243a");
      Check ("hash(0) extended last 3 bytes",
             To_Hex (Ext (128 .. 130)),
             "cce14d");
   end;

   New_Line;
   Put_Line ("--- Incremental API Tests ---");
   New_Line;

   declare
      H     : BLAKE3.Hasher;
      Input : constant BLAKE3.Byte_Array := Make_Input (2048);
   begin
      BLAKE3.Init (H);
      BLAKE3.Update (H, Input (0 .. 1023));
      BLAKE3.Update (H, Input (1024 .. 2047));
      BLAKE3.Final (H, Hash_32);
      Check ("incremental hash(2048)",
             To_Hex (Hash_32),
             "e776b6028c7cd22a4d0ba182a8bf6220"
             & "5d2ef576467e838ed6f2529b85fba24a");
   end;

   Put_Line ("=== Tests Complete ===");

end Test_Blake3;
