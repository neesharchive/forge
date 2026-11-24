package body Forge.Mesh with SPARK_Mode is

   procedure Clear (M : in out Tri_Mesh) is
   begin
      M.NV := 0;
      M.NT := 0;
   end Clear;

   procedure Add_Vertex
     (M : in out Tri_Mesh; P : Vec3; Index : out Vertex_Index; Ok : out Boolean) is
   begin
      if M.NV >= M.Cap_V then
         Index := 0;
         Ok := False;
      else
         M.NV := M.NV + 1;
         M.V (M.NV) := P;
         Index := M.NV;
         Ok := True;
      end if;
   end Add_Vertex;

   procedure Add_Triangle (M : in out Tri_Mesh; A, B, C : Vertex_Index; Ok : out Boolean) is
   begin
      if M.NT >= M.Cap_T then
         Ok := False;
      else
         M.NT := M.NT + 1;
         M.T (M.NT) := (A, B, C);
         Ok := True;
      end if;
   end Add_Triangle;

   procedure Copy (From : Tri_Mesh; To : out Tri_Mesh; Ok : out Boolean) is
   begin
      To.V := [others => Origin];
      To.T := [others => (0, 0, 0)];
      To.NV := 0;
      To.NT := 0;
      if From.NV > To.Cap_V or else From.NT > To.Cap_T then
         Ok := False;
         return;
      end if;
      for I in 1 .. From.NV loop
         To.V (I) := From.V (I);
         pragma Loop_Invariant (To.NV = 0 and then To.NT = 0);
         pragma Loop_Invariant (for all J in 1 .. I => To.V (J) = From.V (J));
      end loop;
      for I in 1 .. From.NT loop
         To.T (I) := From.T (I);
         pragma Loop_Invariant (To.NV = 0 and then To.NT = 0);
         pragma Loop_Invariant (for all J in 1 .. I => To.T (J) = From.T (J));
      end loop;
      To.NV := From.NV;
      To.NT := From.NT;
      Ok := True;
   end Copy;

   ---------------------------------------------------------------------

   function Is_Watertight (M : Tri_Mesh) return Boolean is
   begin
      return Topology_Of (M.T (1 .. M.NT));
   end Is_Watertight;

   ---------------------------------------------------------------------

   function Normal (M : Tri_Mesh; I : Triangle_Index) return Vec3 is
      A : constant Vec3 := M.V (M.T (I).A);
      B : constant Vec3 := M.V (M.T (I).B);
      C : constant Vec3 := M.V (M.T (I).C);
   begin
      return Cross (B - A, C - A);
   end Normal;

   Term_Limit : constant Scalar := Scalar (2 ** 54);

   function Volume_Term (A, B, C : Vec3) return Scalar
     with Pre => Measure_Point (A) and then Measure_Point (B) and then Measure_Point (C),
          Post => Volume_Term'Result in -Term_Limit .. Term_Limit;

   function Volume_Term (A, B, C : Vec3) return Scalar is
      N : constant Vec3 := Cross (B, C);
      Cross_Limit : constant Scalar := Scalar (2 ** 35);
   begin
      pragma Assert (N.X in -Cross_Limit .. Cross_Limit);
      pragma Assert (N.Y in -Cross_Limit .. Cross_Limit);
      pragma Assert (N.Z in -Cross_Limit .. Cross_Limit);
      return Dot (A, N);
   end Volume_Term;

   function Volume (M : Tri_Mesh) return Scalar is
      Sum : Scalar := 0.0;
   begin
      for I in 1 .. M.NT loop
         pragma Loop_Invariant (abs Sum <= Scalar (I - 1) * Term_Limit);
         Sum := Sum + Volume_Term (M.V (M.T (I).A), M.V (M.T (I).B), M.V (M.T (I).C));
      end loop;
      return Sum / 6;
   end Volume;

   procedure Bounds (M : Tri_Mesh; Lo, Hi : out Vec3) is
   begin
      Lo := Origin;
      Hi := Origin;
      if M.NV = 0 then
         return;
      end if;
      Lo := M.V (1);
      Hi := M.V (1);
      for I in 2 .. M.NV loop
         Lo := (Scalar'Min (Lo.X, M.V (I).X),
                Scalar'Min (Lo.Y, M.V (I).Y),
                Scalar'Min (Lo.Z, M.V (I).Z));
         Hi := (Scalar'Max (Hi.X, M.V (I).X),
                Scalar'Max (Hi.Y, M.V (I).Y),
                Scalar'Max (Hi.Z, M.V (I).Z));
      end loop;
   end Bounds;

end Forge.Mesh;
