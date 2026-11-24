with Forge.Numerics;

package body Forge.Transform with SPARK_Mode is
   --  Candidate vertices are committed only after range and geometry checks.

   procedure Check_Point (P : Vec3)
     with Post => Measure_Point (P),
          Exceptional_Cases => (Constraint_Error => True);

   procedure Check_Point (P : Vec3) is
   begin
      if abs P.X > Coordinate_Limit or else abs P.Y > Coordinate_Limit
        or else abs P.Z > Coordinate_Limit
      then
         raise Constraint_Error with "coordinate outside modeling range";
      end if;
   end Check_Point;

   procedure Check_Faces (M : Tri_Mesh; Candidate : Vertex_Array)
     with Pre => Well_Formed (M) and then Candidate'First = 1
                 and then Candidate'Length = M.NV
                 and then (for all P of Candidate => Measure_Point (P)),
          Exceptional_Cases => (Constraint_Error => True);

   procedure Check_Faces (M : Tri_Mesh; Candidate : Vertex_Array) is
   begin
      for I in 1 .. M.NT loop
         declare
            A : constant Vec3 := Candidate (M.T (I).A);
            B : constant Vec3 := Candidate (M.T (I).B);
            C : constant Vec3 := Candidate (M.T (I).C);
         begin
            if Cross (B - A, C - A) = Origin then
               raise Constraint_Error with "transform collapses a face";
            end if;
         end;
      end loop;
   end Check_Faces;

   procedure Translate (M : in out Tri_Mesh; By : Vec3) is
      Count : constant Vertex_Index := M.NV;
      Candidate : Vertex_Array (1 .. Count);
   begin
      if not Geometry.Within (By) then
         raise Constraint_Error with "translation outside arithmetic range";
      end if;
      for I in 1 .. M.NV loop
         Candidate (I) := M.V (I) + By;
         Check_Point (Candidate (I));
         pragma Loop_Invariant (for all J in 1 .. I => Measure_Point (Candidate (J)));
      end loop;
      Check_Faces (M, Candidate);
      M.V (1 .. M.NV) := Candidate;
   end Translate;

   procedure Scale (M : in out Tri_Mesh; F : Scalar) is
      Count : constant Vertex_Index := M.NV;
      Candidate : Vertex_Array (1 .. Count);
   begin
      if F > Scalar (2 ** 38) then
         raise Constraint_Error with "scale outside arithmetic range";
      end if;
      for I in 1 .. M.NV loop
         Candidate (I) := M.V (I) * F;
         Check_Point (Candidate (I));
         pragma Loop_Invariant (for all J in 1 .. I => Measure_Point (Candidate (J)));
      end loop;
      Check_Faces (M, Candidate);
      M.V (1 .. M.NV) := Candidate;
   end Scale;

   procedure Rescaled_Point
     (P, Pivot : Vec3; Numerator, Denominator : Scalar; Result : out Vec3)
     with Pre => Numerator > 0.0 and then Denominator > 0.0,
          Global => null, Exceptional_Cases => (Constraint_Error => True);

   procedure Rescaled_Point
     (P, Pivot : Vec3; Numerator, Denominator : Scalar; Result : out Vec3)
     with SPARK_Mode => Off
   is
   begin
      Result := (Pivot.X + Numerics.Rescale (P.X - Pivot.X, Numerator, Denominator),
                 Pivot.Y + Numerics.Rescale (P.Y - Pivot.Y, Numerator, Denominator),
                 Pivot.Z + Numerics.Rescale (P.Z - Pivot.Z, Numerator, Denominator));
   end Rescaled_Point;

   procedure Scale_About
     (M : in out Tri_Mesh; Pivot : Vec3; Numerator, Denominator : Scalar)
   is
      Count : constant Vertex_Index := M.NV;
      Candidate : Vertex_Array (1 .. Count);
   begin
      for I in 1 .. M.NV loop
         Rescaled_Point (M.V (I), Pivot, Numerator, Denominator, Candidate (I));
         Check_Point (Candidate (I));
         pragma Loop_Invariant (for all J in 1 .. I => Measure_Point (Candidate (J)));
      end loop;
      Check_Faces (M, Candidate);
      M.V (1 .. M.NV) := Candidate;
   end Scale_About;

   procedure Rotation_Factors (Degrees : Scalar; C, S : out Scalar)
     with Global => null, Exceptional_Cases => (Constraint_Error => True);

   procedure Rotation_Factors (Degrees : Scalar; C, S : out Scalar)
     with SPARK_Mode => Off
   is
      A : constant Scalar := Scalar (Degrees * Numerics.Pi) / 180;
      Quarter : constant Integer := Integer (Degrees / 90);
   begin
      C := Numerics.Cos (A);
      S := Numerics.Sin (A);
      if Degrees = Scalar (Quarter * 90) then
         case Quarter mod 4 is
            when 0 => C := 1.0; S := 0.0;
            when 1 => C := 0.0; S := 1.0;
            when 2 => C := -1.0; S := 0.0;
            when others => C := 0.0; S := -1.0;
         end case;
      end if;
   end Rotation_Factors;

   procedure Rotate (M : in out Tri_Mesh; About : Axis; Degrees : Scalar) is
      Count : constant Vertex_Index := M.NV;
      Candidate : Vertex_Array (1 .. Count);
      C, S : Scalar;
   begin
      Rotation_Factors (Degrees, C, S);
      if C not in -2.0 .. 2.0 or else S not in -2.0 .. 2.0 then
         raise Constraint_Error with "rotation factors outside arithmetic range";
      end if;
      for I in 1 .. M.NV loop
         pragma Loop_Invariant (for all J in 1 .. I - 1 => Measure_Point (Candidate (J)));
         declare
            P : constant Vec3 := M.V (I);
         begin
            case About is
               when X => Candidate (I) := (P.X, C * P.Y - S * P.Z, S * P.Y + C * P.Z);
               when Y => Candidate (I) := (C * P.X + S * P.Z, P.Y, -S * P.X + C * P.Z);
               when Z => Candidate (I) := (C * P.X - S * P.Y, S * P.X + C * P.Y, P.Z);
            end case;
            Check_Point (Candidate (I));
         end;
      end loop;
      Check_Faces (M, Candidate);
      M.V (1 .. M.NV) := Candidate;
   end Rotate;

end Forge.Transform;
