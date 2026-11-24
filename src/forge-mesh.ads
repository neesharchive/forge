--  Indexed triangle mesh: the one representation every operation reads
--  and writes. Bounded by discriminants, no heap in the kernel; the
--  session allocates meshes, the kernel only computes on them.
--
--  Is_Solid is a topology predicate: at least four triangles, with every
--  edge paired in opposite directions. It does not establish outward
--  winding, nondegenerate faces, vertex manifoldness, or absence of
--  self-intersections. Forge.Validity adds checks; see SPARK.md for scope.
--
--  PROOF TARGET (the "proven geometry" of the project, v1 = topology)
--    M1  No run-time errors in the verified mesh core, under its explicit
--        Well_Formed and numeric preconditions.
--    M2  Is_Watertight is exactly "every directed edge has exactly one
--        reverse twin". State it as a ghost quantifier, prove the body.
--    M3  Primitives produce meshes with Is_Solid (Box is the first proof).
--    M4  Transforms preserve Is_Solid by equality of active index arrays.
--        This proves topology preservation, not geometric orientation.
--    M5  Signed volume and outward orientation: a future geometry theorem
--        requiring embedded, nondegenerate shells and rounding bounds;
--        an iff statement for arbitrary Is_Solid meshes is false.

package Forge.Mesh with SPARK_Mode is

   type Vertex_Index   is range 0 .. 2 ** 24;
   type Triangle_Index is range 0 .. 2 ** 24;
   --  0 is "none"; live indices are 1 .. Count.

   type Triangle is record
      A, B, C : Vertex_Index := 0;
   end record;

   type Vertex_Array   is array (Vertex_Index range <>) of Vec3;
   type Triangle_Array is array (Triangle_Index range <>) of Triangle;

   type Tri_Mesh (Cap_V : Vertex_Index; Cap_T : Triangle_Index) is record
      NV : Vertex_Index   := 0;
      NT : Triangle_Index := 0;
      V  : Vertex_Array (1 .. Cap_V);
      T  : Triangle_Array (1 .. Cap_T);
   end record;

   Measure_Limit : constant Scalar := Scalar (2 ** 17);
   function Measure_Point (P : Vec3) return Boolean is
     (P.X in -Measure_Limit .. Measure_Limit
      and then P.Y in -Measure_Limit .. Measure_Limit
      and then P.Z in -Measure_Limit .. Measure_Limit);
   function Measures_Bounded (M : Tri_Mesh) return Boolean is
     (M.NV <= M.Cap_V and then
        (for all I in 1 .. M.NV => Measure_Point (M.V (I))));
   --  Wide enough for the modeling domain and exact-kernel range tests;
   --  also bounds a full mesh's volume sum within Scalar's range.

   function Well_Formed (M : Tri_Mesh) return Boolean is
     (M.NV <= M.Cap_V and then M.NT <= M.Cap_T
      and then (for all I in 1 .. M.NT =>
                  M.T (I).A in 1 .. M.NV
                  and then M.T (I).B in 1 .. M.NV
                  and then M.T (I).C in 1 .. M.NV
                  and then M.T (I).A /= M.T (I).B
                  and then M.T (I).B /= M.T (I).C
                  and then M.T (I).A /= M.T (I).C));
   --  Every triangle refers to live, distinct vertices. Precondition of
   --  everything below; postcondition of everything that builds a mesh.

   procedure Clear (M : in out Tri_Mesh)
     with Post => M.NV = 0 and then M.NT = 0 and then Well_Formed (M);

   procedure Add_Vertex (M : in out Tri_Mesh; P : Vec3; Index : out Vertex_Index; Ok : out Boolean)
     with Pre  => Well_Formed (M),
          Post => Well_Formed (M)
                  and then (if Ok then M.NV = M.NV'Old + 1 and then Index = M.NV
                            and then M.V (Index) = P
                            else M.NV = M.NV'Old and then Index = 0)
                  and then M.NT = M.NT'Old and then M.T = M.T'Old
                  and then (for all I in 1 .. M.NV'Old => M.V (I) = M.V'Old (I));

   procedure Add_Triangle (M : in out Tri_Mesh; A, B, C : Vertex_Index; Ok : out Boolean)
     with Pre  => Well_Formed (M)
                  and then A in 1 .. M.NV and then B in 1 .. M.NV and then C in 1 .. M.NV
                  and then A /= B and then B /= C and then A /= C,
          Post => Well_Formed (M) and then M.NV = M.NV'Old
                  and then M.V = M.V'Old
                  and then (for all I in 1 .. M.NT'Old => M.T (I) = M.T'Old (I))
                  and then (if Ok then M.NT = M.NT'Old + 1 and then M.T (M.NT) = (A, B, C)
                            else M.NT = M.NT'Old);

   procedure Copy (From : Tri_Mesh; To : out Tri_Mesh; Ok : out Boolean)
     with Pre  => Well_Formed (From),
          Post => Well_Formed (To)
                  and then Ok = (From.NV <= To.Cap_V and then From.NT <= To.Cap_T)
                  and then (if Ok then To.NV = From.NV and then To.NT = From.NT
                            and then (for all I in 1 .. From.NV => To.V (I) = From.V (I))
                            and then (for all I in 1 .. From.NT => To.T (I) = From.T (I))
                            else To.NV = 0 and then To.NT = 0);
   --  Ok = False when To's capacity is too small; To is then empty.

   ---------------------------------------------------------------------
   --  Topology
   ---------------------------------------------------------------------

   subtype Edge_Number is Positive range 1 .. 3;
   function Tail (T : Triangle; K : Edge_Number) return Vertex_Index is
     (case K is when 1 => T.A, when 2 => T.B, when 3 => T.C);
   function Head (T : Triangle; K : Edge_Number) return Vertex_Index is
     (case K is when 1 => T.B, when 2 => T.C, when 3 => T.A);
   function Has_Edge (T : Triangle; A, B : Vertex_Index) return Boolean is
     ((T.A = A and then T.B = B) or else (T.B = A and then T.C = B)
      or else (T.C = A and then T.A = B));

   function Paired_Edge (T : Triangle_Array; I : Triangle_Index; K : Edge_Number)
                        return Boolean is
     ((for some J in T'Range => Has_Edge (T (J), Head (T (I), K), Tail (T (I), K)))
      and then (for all J in T'Range =>
                  (if J /= I then not Has_Edge (T (J), Tail (T (I), K), Head (T (I), K)))))
     with Pre => I in T'Range;
   --  A reverse exists, and the forward edge belongs to this triangle only.
   --  Applying this to every edge also makes each reverse unique.

   function Topology_Of (T : Triangle_Array) return Boolean is
     (for all I in T'Range => (for all K in Edge_Number => Paired_Edge (T, I, K)));
   --  Depends only on the active index array, never on coordinates.

   function Closed_Topology (M : Tri_Mesh) return Boolean is
     (Topology_Of (M.T (1 .. M.NT)))
     with Ghost, Pre => Well_Formed (M);

   function Is_Watertight (M : Tri_Mesh) return Boolean
     with Pre => Well_Formed (M), Post => Is_Watertight'Result = Closed_Topology (M);
   --  Every directed edge (a, b) of every triangle has exactly one
   --  triangle containing the reverse edge (b, a), and no triangle
   --  contains (a, b) twice. That single condition gives closed and
   --  consistently oriented at once. O(NT**2): this is the reference
   --  definition. Forge.Validity.Inspect computes the same answer in
   --  O(NT log NT) (and more); the session uses that one, and the tests
   --  check the two agree.

   function Is_Solid (M : Tri_Mesh) return Boolean is
     (M.NT >= 4 and then Topology_Of (M.T (1 .. M.NT)))
     with Pre => Well_Formed (M);

   ---------------------------------------------------------------------
   --  Measures
   ---------------------------------------------------------------------

   function Volume (M : Tri_Mesh) return Scalar
     with Pre => Well_Formed (M) and then Measures_Bounded (M);
   --  Signed. Positive for an outward-oriented solid. Sum over
   --  triangles of dot (a, cross (b, c)) / 6.

   function Normal (M : Tri_Mesh; I : Triangle_Index) return Vec3
     with Pre => Well_Formed (M) and then Measures_Bounded (M) and then I in 1 .. M.NT;
   --  Unnormalized face normal, cross (b - a, c - a).

   procedure Bounds (M : Tri_Mesh; Lo, Hi : out Vec3)
     with Pre => Well_Formed (M);
   --  Axis-aligned bounding box. Lo = Hi = Origin for an empty mesh.

end Forge.Mesh;
