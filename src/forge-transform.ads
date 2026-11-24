--  Rigid and scaling transforms. Vertices only; topology untouched.
--  M4: Well_Formed and the topology predicate Is_Solid are preserved.
--  Scale requires a positive factor. Numeric rotation/rescaling helpers
--  remain trusted boundaries; see SPARK.md. Rejected candidates raise
--  Constraint_Error before vertices are committed.

with Forge.Mesh; use Forge.Mesh;

package Forge.Transform with SPARK_Mode is

   procedure Translate (M : in out Tri_Mesh; By : Vec3)
     with Pre  => Well_Formed (M) and then Measures_Bounded (M),
          Post => Well_Formed (M) and then Measures_Bounded (M)
                  and then M.NV = M.NV'Old and then M.NT = M.NT'Old
                  and then M.T = M.T'Old
                  and then Is_Solid (M) = Is_Solid (M'Old),
          Exceptional_Cases => (Constraint_Error => True);

   procedure Scale (M : in out Tri_Mesh; F : Scalar)
     with Pre  => Well_Formed (M) and then Measures_Bounded (M) and then F > 0.0,
          Post => Well_Formed (M) and then Measures_Bounded (M)
                  and then M.NV = M.NV'Old and then M.NT = M.NT'Old
                  and then M.T = M.T'Old
                  and then Is_Solid (M) = Is_Solid (M'Old),
          Exceptional_Cases => (Constraint_Error => True);

   procedure Scale_About
     (M : in out Tri_Mesh; Pivot : Vec3; Numerator, Denominator : Scalar)
     with Pre => Well_Formed (M) and then Numerator > 0.0 and then Denominator > 0.0,
          Post => Well_Formed (M) and then Measures_Bounded (M)
                  and then M.NV = M.NV'Old and then M.NT = M.NT'Old
                  and then M.T = M.T'Old
                  and then Is_Solid (M) = Is_Solid (M'Old),
          Exceptional_Cases => (Constraint_Error => True);
   --  Scale by Numerator / Denominator about Pivot. Only final world
   --  coordinates are range checked; the ratio is not quantized first.

   procedure Rotate (M : in out Tri_Mesh; About : Axis; Degrees : Scalar)
     with Pre  => Well_Formed (M) and then Measures_Bounded (M),
          Post => Well_Formed (M) and then Measures_Bounded (M)
                  and then M.NV = M.NV'Old and then M.NT = M.NT'Old
                  and then M.T = M.T'Old
                  and then Is_Solid (M) = Is_Solid (M'Old),
          Exceptional_Cases => (Constraint_Error => True);
   --  Right-hand rule about the given axis through the origin.

end Forge.Transform;
