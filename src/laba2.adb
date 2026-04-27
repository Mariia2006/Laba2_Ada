with Ada.Text_IO; use Ada.Text_IO;
with Ada.Numerics.Discrete_Random;

procedure Laba2 is

   dim : constant Integer := 10_000_000;
   thread_num : constant Integer := 4;

   type Int_Array is array(1..dim) of Integer;
   type Int_Array_Access is access Int_Array;
   
   arr : Int_Array_Access := new Int_Array;

   subtype Index_Range is Integer range 1 .. dim;
   package Random_Index is new Ada.Numerics.Discrete_Random (Index_Range);
   use Random_Index;
   Gen : Generator;

   procedure Init_Arr is
      Random_Pos : Integer;
   begin
      for i in 1..dim loop
         arr(i) := i;
      end loop;

      Reset(Gen);
      Random_Pos := Random(Gen);
      arr(Random_Pos) := -9999;
      
      Put_Line("Negative number -9999 is at index " & Integer'Image(Random_Pos));
   end Init_Arr;

   procedure Part_Min(start_index, finish_index : in Integer; 
                      out_min : out Integer; out_index : out Integer) is
      current_min : Integer := arr(start_index);
      current_index : Integer := start_index;
   begin
      for i in start_index + 1 .. finish_index loop
         if arr(i) < current_min then
            current_min := arr(i);
            current_index := i;
         end if;
      end loop;
      out_min := current_min;
      out_index := current_index;
   end Part_Min;

   protected Min_Manager is
      procedure Set_Part_Min(local_min : in Integer; local_index : in Integer);
      entry Get_Min(global_min : out Integer; global_index : out Integer);
   private
      Tasks_Count : Integer := 0;
      Min_Val : Integer := Integer'Last;
      Min_Idx : Integer := 1;
   end Min_Manager;

   protected body Min_Manager is
      procedure Set_Part_Min(local_min : in Integer; local_index : in Integer) is
      begin
         if local_min < Min_Val then
            Min_Val := local_min;
            Min_Idx := local_index;
         end if;
         Tasks_Count := Tasks_Count + 1;
      end Set_Part_Min;

      entry Get_Min(global_min : out Integer; global_index : out Integer) when Tasks_Count = thread_num is
      begin
         global_min := Min_Val;
         global_index := Min_Idx;
      end Get_Min;
   end Min_Manager;

   task type Min_Thread is
      entry Start(start_index, finish_index : in Integer);
   end Min_Thread;

   task body Min_Thread is
      start_idx, finish_idx : Integer;
      local_min, local_index : Integer;
   begin
      accept Start(start_index, finish_index : in Integer) do
         start_idx := start_index;
         finish_idx := finish_index;
      end Start;
      
      Part_Min(start_idx, finish_idx, local_min, local_index);
      Min_Manager.Set_Part_Min(local_min, local_index);
   end Min_Thread;

   procedure Parallel_Min(global_min : out Integer; global_index : out Integer) is
      Threads : array(1..thread_num) of Min_Thread;
      Chunk_Size : Integer := dim / thread_num;
      Remainder  : Integer := dim mod thread_num;
      Start_Idx  : Integer := 1;
      Finish_Idx : Integer;
   begin
      for i in 1..thread_num loop
         Finish_Idx := Start_Idx + Chunk_Size - 1;
         
         if i <= Remainder then
            Finish_Idx := Finish_Idx + 1;
         end if;
         
         Threads(i).Start(Start_Idx, Finish_Idx);
         Start_Idx := Finish_Idx + 1;
      end loop;

      Min_Manager.Get_Min(global_min, global_index);
   end Parallel_Min;

   Seq_Min, Seq_Idx : Integer;
   Par_Min, Par_Idx : Integer;

begin
   Put_Line("Initializing array (" & Integer'Image(dim) & " elements, " & Integer'Image(thread_num) & " threads)...");
   Init_Arr;

   Part_Min(1, dim, Seq_Min, Seq_Idx);
   Put_Line("");
   Put_Line("--- Single-threaded (Sequential) Search ---");
   Put_Line("Minimum element: " & Integer'Image(Seq_Min) & ", Index: " & Integer'Image(Seq_Idx));

   Parallel_Min(Par_Min, Par_Idx);
   Put_Line("");
   Put_Line("--- Multi-threaded Search ---");
   Put_Line("Minimum element: " & Integer'Image(Par_Min) & ", Index: " & Integer'Image(Par_Idx));
   
end Laba2;