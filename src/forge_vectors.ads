--  Fixed-point vector operations, with explicit product result types.
generic
   type Fixed is delta <>;
   Max_Operand : Fixed;
package Forge_Vectors with SPARK_Mode, Pure is

   type Vector2 is record
      X, Y : Fixed := 0.0;
   end record;

   type Vector3 is record
      X, Y, Z : Fixed := 0.0;
   end record;

   function Within (A : Vector2) return Boolean is
     (A.X in -Max_Operand .. Max_Operand and then A.Y in -Max_Operand .. Max_Operand);
   function Within (A : Vector3) return Boolean is
     (A.X in -Max_Operand .. Max_Operand and then A.Y in -Max_Operand .. Max_Operand
      and then A.Z in -Max_Operand .. Max_Operand);
   --  The instance chooses a domain whose products and sums fit Fixed.

   Zero2 : constant Vector2 := (0.0, 0.0);
   Zero3 : constant Vector3 := (0.0, 0.0, 0.0);

   function "+" (A, B : Vector2) return Vector2 is (A.X + B.X, A.Y + B.Y)
     with Pre => Within (A) and then Within (B);
   function "-" (A, B : Vector2) return Vector2 is (A.X - B.X, A.Y - B.Y)
     with Pre => Within (A) and then Within (B);
   function "-" (A : Vector2) return Vector2 is (-A.X, -A.Y);
   function "*" (A : Vector2; S : Fixed) return Vector2 is (A.X * S, A.Y * S)
     with Pre => Within (A) and then S in -Max_Operand .. Max_Operand;
   function "*" (A : Vector2; S : Integer) return Vector2 is (A.X * S, A.Y * S)
     with Pre => Within (A);
   function Dot (A, B : Vector2) return Fixed is
     (Fixed (A.X * B.X) + Fixed (A.Y * B.Y))
     with Pre => Within (A) and then Within (B);

   function "+" (A, B : Vector3) return Vector3 is (A.X + B.X, A.Y + B.Y, A.Z + B.Z)
     with Pre => Within (A) and then Within (B);
   function "-" (A, B : Vector3) return Vector3 is (A.X - B.X, A.Y - B.Y, A.Z - B.Z)
     with Pre => Within (A) and then Within (B);
   function "-" (A : Vector3) return Vector3 is (-A.X, -A.Y, -A.Z);
   function "*" (A : Vector3; S : Fixed) return Vector3 is (A.X * S, A.Y * S, A.Z * S)
     with Pre => Within (A) and then S in -Max_Operand .. Max_Operand;
   function "*" (A : Vector3; S : Integer) return Vector3 is (A.X * S, A.Y * S, A.Z * S)
     with Pre => Within (A);
   function Dot (A, B : Vector3) return Fixed is
     (Fixed (A.X * B.X) + Fixed (A.Y * B.Y) + Fixed (A.Z * B.Z))
     with Pre => Within (A) and then Within (B);
   function Cross (A, B : Vector3) return Vector3 is
     (Fixed (A.Y * B.Z) - Fixed (A.Z * B.Y),
      Fixed (A.Z * B.X) - Fixed (A.X * B.Z),
      Fixed (A.X * B.Y) - Fixed (A.Y * B.X))
     with Pre => Within (A) and then Within (B);

   type Axis is (X, Y, Z);

end Forge_Vectors;
