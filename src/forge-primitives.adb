with Forge.Numerics;

package body Forge.Primitives with SPARK_Mode is
   --  Geometry is quantized to the fixed-point grid.

   procedure Box (M : in out Tri_Mesh; W, H, D : Scalar; Ok : out Boolean) is
      X : constant Scalar := W / 2;
      Y : constant Scalar := H / 2;
      Z : constant Scalar := D / 2;
      --  Corners: bit 0 = +X, bit 1 = +Y, bit 2 = +Z, numbered 1 .. 8.
      Corners : constant Vertex_Array (1 .. 8) :=
        [(-X, -Y, -Z), (X, -Y, -Z), (-X, Y, -Z), (X, Y, -Z),
         (-X, -Y,  Z), (X, -Y,  Z), (-X, Y,  Z), (X, Y,  Z)];
      --  Twelve triangles, each CCW seen from outside.
      Faces : constant Triangle_Array (1 .. 12) :=
        [(1, 3, 2), (2, 3, 4),   --  -Z
         (5, 6, 7), (6, 8, 7),   --  +Z
         (1, 2, 5), (2, 6, 5),   --  -Y
         (3, 7, 4), (4, 7, 8),   --  +Y
         (1, 5, 3), (3, 5, 7),   --  -X
         (2, 4, 6), (4, 8, 6)];  --  +X
   begin
      Clear (M);
      Ok := False;
      if M.Cap_V < 8 or else M.Cap_T < 12 then
         return;
      end if;
      --  Split the finite face-table lemma into small, unrolled proof goals.
      for K in Edge_Number loop
         pragma Assert (Paired_Edge (Faces, 1, K));
         pragma Assert (Paired_Edge (Faces, 2, K));
         pragma Assert (Paired_Edge (Faces, 3, K));
         pragma Assert (Paired_Edge (Faces, 4, K));
         pragma Assert (Paired_Edge (Faces, 5, K));
         pragma Assert (Paired_Edge (Faces, 6, K));
         pragma Assert (Paired_Edge (Faces, 7, K));
         pragma Assert (Paired_Edge (Faces, 8, K));
         pragma Assert (Paired_Edge (Faces, 9, K));
         pragma Assert (Paired_Edge (Faces, 10, K));
         pragma Assert (Paired_Edge (Faces, 11, K));
         pragma Assert (Paired_Edge (Faces, 12, K));
      end loop;
      pragma Assert (Topology_Of (Faces));
      M.V (1 .. 8) := Corners;
      M.T (1 .. 12) := Faces;
      M.NV := 8;
      M.NT := 12;
      pragma Assert (Is_Solid (M));
      Ok := X > 0.0 and then Y > 0.0 and then Z > 0.0;
      for I in 1 .. M.NT loop
         if Normal (M, I) = Origin then
            Ok := False;
         end if;
         pragma Loop_Invariant (Is_Solid (M));
      end loop;
      if not Ok then
         Clear (M);
      end if;
   end Box;

   procedure Cylinder
     (M : in out Tri_Mesh; R, H : Scalar; Segments : Positive; Ok : out Boolean)
     with SPARK_Mode => Off
   is
      Half : constant Scalar := H / 2.0;
      Bot, Top : array (1 .. Max_Segments) of Vertex_Index;
      CB, CT   : Vertex_Index;  --  cap centres
      Two_Pi   : constant Scalar := 2.0 * Numerics.Pi;
      procedure Tri (A, B, C : Vertex_Index);
      procedure Tri (A, B, C : Vertex_Index) is
      begin
         if Ok then
            Add_Triangle (M, A, B, C, Ok);
         end if;
      end Tri;
   begin
      Clear (M);
      Add_Vertex (M, (0.0, 0.0, -Half), CB, Ok);
      if not Ok then
         return;
      end if;
      Add_Vertex (M, (0.0, 0.0,  Half), CT, Ok);
      if not Ok then
         return;
      end if;
      for I in 1 .. Segments loop
         declare
            A : constant Scalar := Scalar (Two_Pi * Scalar (I - 1)) / Segments;
            X : constant Scalar := R * Numerics.Cos (A);
            Y : constant Scalar := R * Numerics.Sin (A);
         begin
            Add_Vertex (M, (X, Y, -Half), Bot (I), Ok);
            if not Ok then
               Clear (M);
               return;
            end if;
            Add_Vertex (M, (X, Y,  Half), Top (I), Ok);
            if not Ok then
               Clear (M);
               return;
            end if;
         end;
      end loop;
      for I in 1 .. Segments loop
         declare
            J : constant Positive := (if I = Segments then 1 else I + 1);
         begin
            Tri (CB, Bot (J), Bot (I));                --  bottom cap, faces -Z
            Tri (CT, Top (I), Top (J));                --  top cap, faces +Z
            Tri (Bot (I), Bot (J), Top (J));           --  wall
            Tri (Bot (I), Top (J), Top (I));
         end;
      end loop;
      if Ok then
         for I in 1 .. M.NT loop
            if Normal (M, I) = Origin then
               Ok := False;
            end if;
         end loop;
      end if;
      if not Ok then
         Clear (M);
      end if;
   end Cylinder;

   procedure Sphere (M : in out Tri_Mesh; R : Scalar; Ok : out Boolean)
     with SPARK_Mode => Off
   is
      Segments : constant := 16;
      Rings : constant := 7;
      Vertices : array (1 .. Rings, 1 .. Segments) of Vertex_Index;
      Bottom, Top : Vertex_Index;
      procedure Tri (A, B, C : Vertex_Index);
      procedure Tri (A, B, C : Vertex_Index) is
      begin
         if Ok then
            Add_Triangle (M, A, B, C, Ok);
         end if;
      end Tri;
   begin
      Clear (M);
      Ok := False;
      if M.Cap_V < 114 or else M.Cap_T < 224 then
         return;
      end if;
      Add_Vertex (M, (0.0, 0.0, -R), Bottom, Ok);
      Add_Vertex (M, (0.0, 0.0, R), Top, Ok);
      for I in 1 .. Rings loop
         for J in 1 .. Segments loop
            declare
               Latitude : constant Scalar := -Numerics.Pi / 2
                 + Numerics.Pi * I / 8;
               Longitude : constant Scalar := Numerics.Pi * (2 * (J - 1)) / 16;
               Radius : constant Scalar := R * Numerics.Cos (Latitude);
            begin
               Add_Vertex (M, (Radius * Numerics.Cos (Longitude), Radius * Numerics.Sin (Longitude),
                               R * Numerics.Sin (Latitude)), Vertices (I, J), Ok);
            end;
         end loop;
      end loop;
      for J in 1 .. Segments loop
         declare
            Next : constant Positive := (if J = Segments then 1 else J + 1);
         begin
            Tri (Bottom, Vertices (1, Next), Vertices (1, J));
            Tri (Top, Vertices (Rings, J), Vertices (Rings, Next));
            for I in 1 .. Rings - 1 loop
               Tri (Vertices (I, J), Vertices (I, Next), Vertices (I + 1, Next));
               Tri (Vertices (I, J), Vertices (I + 1, Next), Vertices (I + 1, J));
            end loop;
         end;
      end loop;
      if Ok then
         for I in 1 .. M.NT loop
            if Normal (M, I) = Origin then
               Ok := False;
            end if;
         end loop;
      end if;
      if not Ok then
         Clear (M);
      end if;
   end Sphere;

end Forge.Primitives;
