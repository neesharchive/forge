# SPARK verification

SPARK proofs and executable tests serve different purposes. The proof gate
checks all verification conditions in the units listed below, under their
preconditions. A successful flow-only run does not establish arithmetic safety
or functional postconditions. Check counts include generated obligations and
are not a measure of feature coverage.

## Requirements and evidence

| Target | Checked guarantee | Remaining work |
| --- | --- | --- |
| M1: safe mesh operations | `Forge.Mesh` bodies: initialization, indexing, arithmetic, termination, and contracts. `Clear`, append operations, and `Copy` specify counts, capacity failures, stored data, and preservation of existing contents. The instantiated fixed-point vector operations and integer expressions in `Forge.Exact` are also proved. | This is not a whole-library absence-of-run-time-errors claim. The excluded bodies below still need verification. |
| M2: reference topology | `Is_Watertight` equals the ghost `Closed_Topology` model. Every directed edge has a reverse, and each forward occurrence is unique; requiring this for every edge also makes the reverse unique. The executable reference uses this definition directly. | Prove that the sorted-edge part of `Forge.Validity.Inspect` agrees with this reference. Its additional vertex-manifold test is deliberately stronger. |
| M3: primitive output | `Box` proves `Well_Formed`, bounded coordinates, and `Is_Solid` on success. Failure leaves an empty mesh. Its constant face table has checked edge-pairing lemmas. | Cylinder and sphere generation remain outside SPARK. Their geometry and outward winding are covered by executable tests, not formal proofs. |
| M4: transform preservation | All four public transform bodies preserve counts, the complete triangle array, `Well_Formed`, and `Is_Solid` on normal return. Candidates are range checked and checked for collapsed faces before committing. | Rotation factors and pivot rescaling are explicit numeric boundaries. Correct trigonometry, geometric orientation, and absence of new intersections are not proved. Failure rollback is tested; it is not an exceptional postcondition proof for this by-copy-capable mesh type. |
| M5: volume and orientation | `Mesh.Volume` has proved safe arithmetic within `Measures_Bounded`. Tests exercise positive and negative winding and numeric boundaries. | A geometric orientation theorem remains open. Positive total signed volume does not establish outward winding for every component of an arbitrary mesh. Fixed-point rounding must also be accounted for. |

`Mesh.Is_Solid` means at least four triangles with closed, consistently paired
edges. It does not check vertex manifoldness, nonzero geometric face area,
self-intersections, outward winding, or the nesting of shells. In particular,
reversing every triangle preserves this predicate and reverses signed volume.
`Validity.Report.Solid` adds vertex manifoldness and a positive total volume;
it still is not a proof that shells are embedded and correctly nested.

## Numeric domains

- Coordinates use the existing `2**-32` mm grid. The modeling interface keeps
  coordinates within `Coordinate_Limit` (10,000 mm).
- The verified `Forge.Geometry` instance accepts vector operands whose
  components have magnitude at most `2**38`; scalar multiplication also bounds
  the factor. Results need not remain in that operand domain. Check the
  precondition before feeding a large result into another vector operation.
- `Mesh.Normal` and `Mesh.Volume` require `Measures_Bounded`: active coordinate
  magnitudes at most `2**17` mm. A volume term is bounded by `2**54`, and at most
  `2**24` triangles fit the mesh index type, keeping accumulation inside Scalar.
  This is an arithmetic bound, not an extension of the modeling interface.
- `Box` dimensions are positive and at most twice `Measure_Limit`. Dimensions
  or faces that collapse on the grid are rejected. Its topology proof does not
  establish a real-valued volume formula or outward winding.
- `Forge.Exact.Cross` accepts components through `2**48` inclusive and proves
  result components through `2**97`. Range predicates safely reject the most
  negative signed integer without taking its absolute value.
- The full exact CSG pipeline's `2**47`-step coordinate limit remains an
  implementation bound supported by tests and arithmetic analysis. The wide
  arithmetic and plane/intersection routines are not yet formally verified.

## Proof boundaries

The selected proof units are `forge.ads`, `forge-exact.ads`, `forge-mesh.adb`,
`forge-primitives.adb`, and `forge-transform.adb`. Their explicit exclusions are:

- Root `Length` and `Normalized`, including elementary numeric calculations.
- `Forge.Exact` body routines: scalar/grid conversions, `Fits`, wide arithmetic,
  `Dot`, `High`, `Sign`, `Side`, and `Crossing`. The expression functions in the
  specification, including `Cross`, are in the verified scope.
- `Primitives.Cylinder` and `Primitives.Sphere`.
- `Transform.Rotation_Factors` and `Transform.Rescaled_Point`. These small
  routines may return numeric candidates or raise `Constraint_Error`. They
  cannot access the mesh or globals. Their results are validated by the proved
  transform bodies; numeric accuracy is still trusted and tested.

Outside those units, the validity checker, CSG implementation, parser, session,
solid trees, exporters, GUI, and Bedrock are not covered by this functional
proof gate. Project-wide flow analysis checks the code that is in SPARK; it
does not verify bodies declared `SPARK_Mode => Off`.

Contracts at an unproved boundary are assumptions for a caller, not evidence
about that boundary's implementation. Calls from ordinary Ada must satisfy
the preconditions too; assertion-enabled tests exercise these call paths.
No `Assume` pragmas or unproved-check suppressions are used for these targets.

## Running the checks

Use GNAT and GNATprove 16.1.0, as CI does. Bedrock is pinned in `alire.toml` to
the reviewed baseline. With GNATprove available in the Alire environment:

```sh
alr -n exec -- python3 scripts/check_spark.py
```

For a separately installed prover:

```sh
alr -n exec -- python3 scripts/check_spark.py --gnatprove /absolute/path/to/gnatprove
```

CI makes the tool available with `alr -n with gnatprove=16.1.0`; this command
adds a dependency to the local manifest if used outside CI. The script runs:

1. Project-wide `--mode=flow --checks-as-errors=on`, reporting dependencies too.
2. Selected-unit `--mode=all --level=2 --timeout=15 -j4`, treating unproved
   checks and warnings as errors.
3. Coverage checks requiring the documented operations to be analyzed and
   proved, and rejecting new exclusions in the selected units. Marking a
   required body `SPARK_Mode => Off` therefore cannot silently turn CI green.

Reports are `obj/spark-flow/gnatprove/gnatprove.out` and
`obj/spark-proof/gnatprove/gnatprove.out`, also archived by CI. The known Bedrock
`Buffers.Fill` flow warning concerns an unused initial `in out` parameter
value; project flow warnings are reported, while the selected proof scope
enforces warning cleanliness.

Run the executable suite as well:

```sh
cd tests
alr -n build
./bin/tests
```

It checks primitive geometry and volume, transforms and failed-edit rollback,
capacity failures, duplicate and reversed faces, numeric boundaries, agreement
between topology checkers on fixtures, exact plane/intersection behavior, CSG,
and session replay. These tests complement the proofs; they do not discharge
the open theorems above.

## Detailed proof checks

The current GNATprove 16.1.0 reports contain the following obligations. These
are generated proof obligations, not independently written test cases. Counts
can change with contracts, compiler versions, or prover transformations.

| Gate | Initialization | Run-time checks | Assertions | Functional contracts | Termination | Total |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Project flow | 16 | 0 | 0 | 0 | 80 | 96 |
| Selected-unit flow and proof | 14 | 315 | 37 | 63 | 38 | 467 |

Both reports have zero unproved and zero justified obligations. The selected
gate has 52 obligations discharged by flow analysis and 415 discharged by
proof. The gates overlap; adding 96 and 467 does not give a count of distinct
properties. A zero in the flow-only row means that category was not checked
by that mode, rather than that there are no possible failures of that kind.

The exact properties behind the selected proof gate are:

| Operation | Assumptions | Obligations checked |
| --- | --- | --- |
| `Geometry` vector addition/subtraction | Both operands satisfy `Within`, component magnitudes at most `2**38`. | Component arithmetic and conversion results fit the actual `Scalar` instance. Unary negation is checked over Scalar's domain. This does not prove arbitrary instantiations of the generic. |
| `Geometry` multiplication, `Dot`, `Cross` | Vector operands satisfy `Within`; fixed-point scale factors also have magnitude at most `2**38`. | Products, sums, differences, and fixed-point conversions do not overflow their target types. The integer-factor overload is checked too. Results are not promised to satisfy `Within` again. |
| `Exact.Within`, `Max_Abs`, `L1`, `Inner`, point subtraction, `As_Vector`, `Before`, `Is_Zero` | Each function's stated domain; notably `Max_Abs` excludes `Big'First`, `L1` bounds components by `2**120`, and `Inner` bounds both vectors by `2**48`. | Evaluation of the expression functions, including negation, absolute values, integer arithmetic, and comparisons, is safe. Functions without nontrivial arithmetic may generate no run-time obligations. |
| `Exact.Cross` | Both integer vectors have component magnitudes at most `2**48`. | Each component is the stated difference of products, evaluates without signed overflow, and has magnitude at most `2**97`, inclusive. |
| `Mesh.Clear` | No mesh-validity precondition. | Returns `NV = 0`, `NT = 0`, and `Well_Formed`. It does not promise to erase backing arrays. |
| `Mesh.Add_Vertex` | Input mesh is `Well_Formed`. | On success, `NV` increases by one, the returned index equals the new `NV`, and that vertex contains `P`. On failure, `NV` is unchanged and the index is zero. `NT`, the entire triangle array, and all previously active vertices are preserved. Result remains `Well_Formed`. |
| `Mesh.Add_Triangle` | Input mesh is `Well_Formed`; three distinct indices refer to active vertices. | On success, `NT` increases by one and the appended triangle equals `(A, B, C)`; on failure, `NT` is unchanged. `NV`, the entire vertex array, and previously active triangles are preserved. Result remains `Well_Formed`. |
| `Mesh.Copy` | Source is `Well_Formed`. | `Ok` is true exactly when both destination capacities suffice. Success copies counts and every active vertex and triangle, including across different capacities. Failure produces an empty destination. Prefix-copy loop invariants establish the copied contents and final `Well_Formed` result. |
| Edge helpers and `Mesh.Is_Watertight` | Mesh is `Well_Formed`; indexed helper calls use an index in the array's range. | Array access is safe and the returned Boolean equals the ghost `Closed_Topology` predicate. The executable definition checks a reverse occurrence for each directed edge and rejects duplicate forward occurrences. |
| `Mesh.Is_Solid` | Mesh is `Well_Formed`. | Evaluation of `NT >= 4` and the active-array topology predicate is safe. This is the predicate used by the box and transform contracts; it is not an outward-orientation theorem. |
| `Mesh.Normal` | `Well_Formed`, `Measures_Bounded`, and a live triangle index. | Triangle/vertex accesses, edge differences, and their fixed-point cross product are safe. There is no postcondition asserting a nonzero or unit-length result. |
| `Mesh.Volume_Term` and `Mesh.Volume` | Active vertex magnitudes at most `2**17` and a `Well_Formed` mesh. | Cross-product components are bounded by `2**35`; each dot-product term is bounded by `2**54`. Before triangle `I`, `abs Sum <= (I - 1) * 2**54`; with at most `2**24` triangles this proves safe accumulation and division by six. No functional postcondition establishes exact real-valued volume or winding. |
| `Mesh.Bounds` | Mesh is `Well_Formed`. | Initialization, vertex indexing, and min/max evaluation are safe. There is currently no formal postcondition proving that the result is the tight bounding box; executable checks cover selected bounds. |
| `Primitives.Box` | Positive dimensions at most `2 * Measure_Limit`. | Safe capacity handling and array writes; paired-edge lemmas for all 12 faces and all three edges; `Well_Formed` and bounded output. Success has 8 vertices, 12 triangles, and `Is_Solid`; failure has zero active vertices and triangles. The face-validation loop preserves topology while detecting grid collapse. |
| `Transform.Check_Point` / `Check_Faces` | Candidate array has the expected range and bounded points before face access. | Successful point checks establish `Measure_Point`; face access and cross products are safe. Deliberate `Constraint_Error` rejection is permitted by the exceptional contracts. There is no formal postcondition that every candidate face has nonzero area. |
| All four public transforms | Their public preconditions; declared effects of the two excluded numeric helpers are trusted. | Candidate-prefix invariants establish bounded coordinates. Normal return preserves `NV`, `NT`, the entire triangle array, `Well_Formed`, and the truth value of `Is_Solid`, and establishes `Measures_Bounded`. Numeric accuracy and exceptional rollback are not part of this proof. |

`scripts/check_spark.py` additionally requires proofs for 17 named operations,
rejects unexpected skipped bodies, and rejects nonzero reported `Assume`
counts. Its coverage guard was exercised with a missing required proof, an
unexpected exclusion, and an injected assumption report; each was rejected.
Those guard checks are separate from the 209 Ada checks below.

## Executable test inventory

All Ada cases are in [tests/src/tests.adb](tests/src/tests.adb). Each `Check`
prints `PASS` or `FAIL`; accumulated failures set a failing process exit code.
Expected-exception cases explicitly fail if the operation returns normally.
Unexpected exceptions also fail the run. There is currently no command-line
filter for selecting one test group: `./bin/tests` runs them all.

There are **209 checks on a successful run**, distributed as follows. Parser
round trips and tree edit helpers generate multiple checks from shared code;
counting literal `Check` calls alone does not reproduce this total.

| Procedure | Checks | Scope |
| --- | ---: | --- |
| [Test_Proof_Contracts](tests/src/tests.adb#L56) | 15 | Copies, capacity failures, transform preservation, winding, duplicate edges, numeric boundaries. |
| [Test_Tree](tests/src/tests.adb#L786) | 38 | Nested operations, pivots, rollback, history, persistence, typed API, export. |
| [Test_Fixed](tests/src/tests.adb#L141) | 10 | Grid resolution, elementary arithmetic, decimal parsing, rotation, numeric rejection. |
| [Test_Mesh](tests/src/tests.adb#L180) | 7 | Empty mesh, tetrahedron, flipped/missing face. |
| [Test_Validity](tests/src/tests.adb#L213) | 16 | Manifoldness, Euler characteristic, shells, volume, diagnostics. |
| [Test_Primitives](tests/src/tests.adb#L322) | 14 | Box, cylinder, sphere, transforms, grid collapse. |
| [Test_STL](tests/src/tests.adb#L354) | 3 | Binary STL size, written length, count bytes. |
| [Test_Commands](tests/src/tests.adb#L367) | 50 | 22 parse/format/parse fixtures and 6 parser classification/rejection cases. |
| [Test_Session](tests/src/tests.adb#L417) | 14 | Commands, queries, copies, undo, history, diagnostics. |
| [Test_Exact](tests/src/tests.adb#L513) | 6 | Exact plane classification, conversion, crossing symmetry, crossing residual. |
| [Test_CSG_Kernel](tests/src/tests.adb#L470) | 4 | Workspace limits, successful union, coordinate refusal, input validation. |
| [Test_CSG](tests/src/tests.adb#L543) | 32 | Boolean geometry, topology, failures, recomputation, replay, chained cuts. |

Unless a case states otherwise, approximate comparisons use:

```text
Near(actual, expected, tolerance = 1e-9)
    := abs(actual - expected) <= tolerance * max(1, abs(expected))
```

This is a relative tolerance for magnitudes above one and an absolute tolerance
below one. Equality assertions do not use this tolerance. Coordinates and
lengths below are in millimetres; areas and volumes are in mm² and mm³.

### Contract and boundary fixtures — 15 checks

| Case | Setup and exact assertion |
| --- | --- |
| Copy contents | Copy a `2 x 4 x 6` box from capacities `(8, 24)` to `(12, 32)`. Assert success, equal counts, and equality of both active array slices. |
| Copy vertex capacity | Copy that box to capacities `(7, 24)`. Assert failure and `NV = NT = 0`. |
| Copy triangle capacity | Copy to `(8, 11)`. Assert failure and `NV = NT = 0`. |
| Box vertex capacity | Build a `2 x 2 x 2` box in `(7, 24)`. Assert failure and empty output. |
| Box triangle capacity | Build that box in `(8, 11)`. Assert failure and empty output. |
| Transform index preservation | On the original box, translate by `(1, -2, 3)`, scale by `2`, rotate about Z by `90°`, then scale about `(1, 1, 1)` by `3/2`. Assert active triangles equal the original copy and `Is_Solid` remains true. This assertion checks the sequence, rather than checking after each individual operation. |
| Arithmetic-range rollback | Translate by `(2**39, 0, 0)`. Require `Constraint_Error` and equality of active vertex and triangle slices with a saved copy. |
| Collapsing-scale rollback | Scale by `Scalar'Small`. Require `Constraint_Error` and equality of both active slices with the saved copy. |
| Winding distinction | Swap the first two indices of every face. Assert `Is_Solid` still holds while `Volume < 0`. |
| Duplicate sheets | Duplicate every active face using the same vertices. Assert `Is_Watertight = False`, despite each copy having reverse edges. |
| Full vertex append | Fill a one-vertex mesh with `(1, 2, 3)`, then append `Origin`. Assert failure, returned index zero, `NV = 1`, and preservation of the original vertex. |
| Measure boundary | Build a box with all dimensions `2 * Measure_Limit = 262144`. Assert success, `Measures_Bounded`, and exact volume `2**54`. |
| Exact cross-product boundary | Inputs `(L, L, 0)` and `(-L, L, 0)`, with `L = 2**48`. Assert result `(0, 0, 2**97)` exactly. |
| Minimum signed integer | Assert `Within((Big'First, 0, 0), Big'Last) = False`, without an absolute-value overflow. |
| Negative bound | Assert `Within((0, 0, 0), -1) = False`. |

The rollback comparisons cover active contents. The transform proof separately
preserves the entire triangle backing array on normal return; these exception
tests do not establish a formal rollback guarantee for every mesh.

### Fixed-point fixtures — 10 checks

| Case | Assertion |
| --- | --- |
| Grid | `Scalar'Small = 2**-32` exactly. |
| Square root | `Length((3, 4, 0))` is `Near` 5. |
| Large volume | A `10000 x 10000 x 10000` box succeeds and has volume exactly `1e12`. |
| Negative grid unit | Parsing `translate a -0.00000000023283064365386962890625 0.1 0` succeeds and produces `By.X = -Scalar'Small`. |
| Decimal round trip | Formatting and reparsing that command preserves the entire translation vector exactly. |
| Quarter turns | Four `90°` Z rotations of a `2 x 2 x 2` box restore its first vertex exactly. This assertion does not compare every vertex. |
| Modeling-range rejection | Translating that box by `(10000, 0, 0)` raises `Constraint_Error` and preserves its first vertex. |
| Collapsed box | A box with width `Scalar'Small` and other dimensions 2 is rejected and has `NT = 0`. |
| Failed edit history | Session command `translate a 10000 0 0` fails after creating a box; history stays at one edit. |
| Recovery | A subsequent `info a` succeeds. |

### Mesh fixtures — 7 checks

The tetrahedron uses vertices `(0,0,0)`, `(1,0,0)`, `(0,1,0)`, `(0,0,1)` and
outward faces `(1,3,2)`, `(1,2,4)`, `(1,4,3)`, `(2,3,4)`.

1. Clearing the mesh makes it `Well_Formed`.
2. The empty mesh is not `Is_Solid`.
3. The complete tetrahedron is `Well_Formed`.
4. It is `Is_Watertight`.
5. Its volume is `Near(1/6)`.
6. Flipping its last face to `(3,2,4)` makes it not watertight.
7. Restoring the face and reducing `NT` to three also makes it not watertight.

### Validity fixtures — 16 checks

| Fixture | Individual assertions |
| --- | --- |
| Outward unit tetrahedron | (1) Solid, watertight, manifold. (2) 4 vertices, 6 edges, Euler characteristic 2, one shell, genus 0. (3) Volume `Near(1/6)` and area `Near(1.5 + 0.866025403784439)`. |
| Two tetrahedra sharing only one vertex | (4) Both reference and fast edge checks still say watertight. (5) Exactly one nonmanifold vertex and not solid. (6) Diagnostic exactly `1 nonmanifold vertex`. (7) Euler characteristic 3. |
| Two separate tetrahedra, second offset by `(5,0,0)` | (8) Solid, two shells, Euler characteristic 4, genus 0. |
| Remove one face from that pair | (9) Exactly three open edges; fast and reference checks both reject watertightness. (10) Diagnostic exactly `3 open edges`. |
| Restore the face with reversed winding | (11) Repeated-edge count is positive, and both watertight checks reject it. |
| Single tetrahedron with reversed orientation | (12) Watertight and manifold with negative volume, but not `Report.Solid`. (13) Diagnostic exactly `inside out (volume is not positive)`. |
| `2 x 3 x 4` box | (14) Solid with 8 vertices, 18 edges, Euler characteristic 2. |
| Radius-1, height-2, 64-segment cylinder | (15) Solid, genus 0, zero slivers and zero degenerate faces. (16) Fast `Watertight` agrees with the reference predicate. |

### Primitive and transform fixtures — 14 checks

| Fixture | Individual assertions |
| --- | --- |
| `2 x 3 x 4` box | (1) Build succeeds. (2) `Is_Solid`. (3) Volume `Near(24)`. (4) Bounds have `Lo.X Near(-1)` and `Hi.Z Near(2)`; the other four bound components are not asserted here. |
| Radius-1, height-2, 64-segment cylinder | (5) Build succeeds. (6) `Is_Solid`. (7) 130 vertices and 256 triangles. (8) Volume `Near(6.2832, tolerance=2e-3)`. |
| Transform that cylinder | (9) Translation by `(5,0,0)` preserves the same approximate volume and `Is_Solid`. (10) A `90°` X rotation preserves `Is_Solid`. (11) Scale by 2 produces volume `Near(8 * 6.2832, tolerance=2e-3)`. |
| Radius-1 sphere | (12) Build succeeds with 114 vertices, 224 triangles, and `Is_Solid`. (13) Signed volume lies strictly between 3.8 and 4.2. |
| Radius-`Scalar'Small` sphere | (14) Build fails and leaves `NT = 0`. |

### Binary STL fixtures — 3 checks

A unit box supplies 12 triangles. The tests separately assert:

1. `STL.Size(M) = 84 + 50 * 12 = 684` bytes.
2. `STL.Write` reports exactly 684 bytes written.
3. Count-field bytes 81 and 82 are 12 and zero. This Ada check does not inspect
   all four count bytes or decode every exported vertex; CLI checks below add
   full count decoding and selected coordinate checks.

### Command grammar fixtures — 50 checks

Each of these 22 inputs generates two checks: initial parsing succeeds, then
`Parse(Image(command))` succeeds and its formatted image equals the first
formatted image. This establishes canonical textual round trips, not a
field-by-field equality check for every command record.

```text
box a 1 2.5 3
cylinder c 1 2 12
translate a -1 0 2.25
rotate a y 45
scale a 0.5
union u a c
difference d a c
intersect i a c
difference a a c
check a
copy k a
delete k
cube c 2 1.5 2 3 0.125
sphere s 0.125
move c 1 2 3
resize c 0.1
intersect g a b c d
difference g a b c
tree
history
redo
export workspace.stl
```

Six additional checks reject `box a 1 2`, `box bad-name 1 2 3`, `frobnicate x`,
and `cylinder c 1 2 2`, and classify `# a comment` as `Comment` and an all-space
line as `Empty`. The Boolean fixture `difference a a c` is accepted by the
parser; whether operands are valid in a session is a separate concern.

### Session fixtures — 14 checks

1. `box a 10 10 10` succeeds and creates one solid.
2. `info a` succeeds and contains `solid yes`.
3. After translating `a` and copying it to `b`, copying succeeds, solid count
   is two, and history length is three.
4. `info nothere` fails.
5. `union u a b` succeeds, solid count becomes three, and history length four.
6. Undo removes that union: two solids and history length three.
7. Three further undos leave no solids and no active history.
8. Undo on empty history fails.
9. After creating a new unit box, `scale a 0` fails without adding history.
10. Its mesh view has 12 triangles.
11. Its first history line equals `box a 1 1 1` exactly.
12. `check a` succeeds and contains `solid yes`.
13. That query leaves history length one.
14. Subtracting two radius-0.5, 16-segment holes, offset to X = ±1.5, from a
    `6 x 4 x 2` plate produces a successful `check` response containing the
    exact substring ` genus 2 euler -2 `.

### Exact plane arithmetic — 6 checks

This group directly exercises `Forge.Exact`, including routines whose bodies
are still outside SPARK. `Point` components are integer counts of grid steps;
one step is `2**-32` mm, approximately 0.2328306437 picometres.

The shared plane fixture is:

```text
A  = To_Point((1,       2,        3))
B  = To_Point((9999.5,  3.25,     7))
C  = To_Point((5,       8888.125, 9))
N  = Cross(B - A, C - A)
On = 2*B - C                -- (19994, -8881.625, 5) mm
Up = On + (0, 0, 1 step)
Dn = On - (0, 0, 1 step)
P  = To_Point((0, 0,  100))
Q  = To_Point((0, 0, -100))
```

The decimal fixture coordinates are exactly representable on the binary grid.
`On` is an affine combination of plane points and is exactly coplanar; it is
also outside the 10000 mm modeling interface while inside Exact's 32768 mm
coordinate limit. For this fixture the magnitudes of `Dot(N, P-A)` and
`Dot(N, Q-A)` each need 130 bits, exercising the `Wide` path beyond a signed
128-bit accumulator. That fixture calculation does not prove the general
`Wide` implementation.

| Test label | Exact assertion | What the case establishes |
| --- | --- | --- |
| `exact: a point on a tilted plane is exactly on it` | `Side(N, A, On, 0) = 0`. | Exact cancellation at one constructed coplanar point, with zero tolerance. |
| `exact: one grid step (0.23 pm) above and below it is seen` | `Side(N,A,Up,0) = -Side(N,A,Dn,0)` and the first sign is nonzero. | A one-step Z displacement on each side is not collapsed to coplanar, and signs are opposite. The assertion does not independently require which sign is positive. |
| `exact: the side test agrees from every point of the plane` | `Side(N,A,Up,0) = Side(N,B,Up,0) = Side(N,C,Up,0)`. | Classification is unchanged when the plane anchor is A, B, or C for this query. Despite the label, this is three anchors, not every point of the plane. |
| `exact: steps round trip` | `To_Vec3(To_Point((1.5,-2.25,9999))) = (1.5,-2.25,9999)`. | Exact conversion round trip for one vector containing positive, negative, fractional, and large coordinates. It does not exhaust the grid or directly test the `Fits` boundary. |
| `exact: a crossing is the same point from either end` | `Crossing(N,A,P,Q) = Crossing(N,A,Q,P)`. | All three integer output components are identical when endpoints are reversed. This checks deterministic endpoint ordering on one crossing. |
| `exact: a crossing lands within a grid step of the plane` | `Side(N,A,Crossing(N,A,P,Q),L1(N)) = 0`. | The computed point satisfies the classifier's residual tolerance: `abs(Dot(N,X-A)) <= abs(N.X)+abs(N.Y)+abs(N.Z)`. This is the residual envelope allowed by one-step perturbations in each coordinate, not an assertion of exact coplanarity or a Euclidean distance of at most one step. |

The two crossing checks reuse `Side`, `Dot`, and the plane normal; they do not
compare against an independent rational intersection oracle. They do not
explicitly assert that the result is inside the segment or that every
component is the nearest representable coordinate. The direct exact-arithmetic
coverage is completed by the three contract/boundary cases above: maximal
`Cross`, `Big'First` rejection, and negative-limit rejection.

Missing direct fixtures include coordinates at and immediately beyond both
ends of `Fits`, zero and axis-aligned normals, all sign/axis permutations,
tolerance values immediately inside/on/outside the threshold, and explicit
`Wide` carry/borrow/sign normalization cases. Crossing tests do not yet cover
near-endpoint intersections, rounding ties, nearly parallel segments, or a
systematic sweep with an independent arbitrary-precision oracle. These are
coverage gaps, not claims that the cases currently fail.

### Direct CSG kernel fixtures — 4 checks

Two `2 x 2 x 2` boxes are used; the second is translated by `(1,1,1)`.

| Case | Exact assertion |
| --- | --- |
| Insufficient workspace | Workspace capacities `(4 polygons, 16 points, 4 nodes)` cause `Workspace_Full`, leave `Result.NT = 0`, and return a nonempty reason (`Last > 0`). The reason text is not compared. |
| Sized workspace | `Size_For` supplies capacities for union. Assert `Success`, volume `Near(15)`, and reference `Is_Watertight`. |
| Out-of-range coordinates | Multiply every coordinate of the second, already translated box by 40000; its coordinates now span 0 through 80000 mm. Assert `Out_Of_Range` and empty result. This is a far-out-of-range fixture, not an immediately-past-boundary test. |
| Open first input | Remove one triangle from the first box, leaving the second out of range. Assert `Input_Not_Solid`, empty result, and reason exactly `first input is not a solid: 3 open edges`. This also fixes the expected validation priority for these two invalid inputs. |

### Session CSG fixtures — 32 checks

`Pair` copies both operands before an operation, preserving the original
shapes for volume comparisons. `Gon(n,r)` is an independent `Long_Float`
regular-polygon area oracle: `n/2 * r**2 * sin(2*pi/n)`. It models the faceted
prism, not an ideal circular cylinder. Approximate comparisons use `Near`
unless a different tolerance is shown.

| Case | Fixture and assertion |
| --- | --- |
| 1–5: overlapping cubes | `[-1,1]^3` and `[0,2]^3`: union volume 15; intersection 1; difference 7; all three `Report.Solid`; fast/reference watertightness agree on the union. These are five checks. |
| 6: shared face | Move the second side-2 cube by `(2,0,0)`. Union has one shell, volume 16, and area 40. |
| 7: shared face planes | Move it instead by `(1,0,0)`. Union has volume 12 and area 32, matching a `3 x 2 x 2` block. |
| 8: disjoint union | Union the original cube with a unit cube translated by `(10,0,0)`. Assert two shells and volume 9. |
| 9: disjoint intersection | Intersection fails with text containing `empty`. History includes the two operand-copy edits but no failed Boolean edit. |
| 10: enclosed void | Subtract a centered unit cube from a side-2 cube. Assert `Report.Solid`, two shells, volume 7. |
| 11: identical operands | Union a cube with its copy. Assert volume 8 and 12 triangles. Despite the test label's “triangle for triangle” wording, it does not compare triangle arrays. |
| 12–14: drilled plate | Subtract a radius-1, height-4, 32-segment pin from a `4 x 4 x 2` plate. Assert solid/genus 1; drilled volume equals plate volume minus half the pin volume; pin volume equals `4 * Gon(32,1)` with tolerance `1e-8`. |
| 15–17: oblique cubes | Rotate a side-2 cube by Z = 30° and X = 20°, then translate `(0.3,0.2,0.1)`. Assert `V(union)+V(intersection)=V(A)+V(B)`, `V(difference)=V(A)-V(intersection)`, and all three results solid. |
| 18–19: crossed pipes | Radius-1 and radius-0.5, height-4, 24-segment cylinders; rotate the thinner one 90° about X. Assert the union/intersection volume identity, then a solid genus-1 difference. |
| 20: equal-pipe pinch | Cross two equal radius-1 pipes. Difference fails, contains `pinches`, and adds no Boolean edit after the two operand copies. |
| 21: point contact | Union side-2 cubes touching only at `(1,1,1)`. Assert failure and diagnostic containing `nonmanifold vertex`. |
| 22: live void result | A new side-2 cube minus a centered unit cube has volume 7 and two shells. |
| 23: operand ownership | Trying to regroup the void's existing operands into another union fails, contains `already an operand of v`, and leaves volume 7. |
| 24: operand movement | Move the inner cube up by 0.5 along Z. Recomputed difference is solid, has one shell, and retains volume 7: the void opens into a pocket. |
| 25: operand deletion | Delete the inner cube. Recomputed result has volume 8 and 12 triangles. |
| 26: undo recomputation | Undo restores the pocket with volume 7 and one shell. |
| 27: replay stability | The earlier oblique union's volume is exactly equal before and after replay. Despite “bit for bit” in the label, this assertion compares one Scalar volume, not complete mesh arrays. |
| 28–29: bracket | Union a `60 x 8 x 40` base and `8 x 50 x 40` wall translated `(-26,29,0)`. Subtract a radius-4, height-10, 24-segment cylinder rotated about X by 90° and translated to X = 15. Assert solid/genus 1 and volume `60*8*40 + 8*50*40 - V(hole)*8/10`. |
| 30–31: ribbed flange and bore | Union radius-40/height-10 flange, radius-22/height-40 hub at Z = 15, and six `20 x 4 x 20` ribs placed around it. Subtract a radius-14, height-80, 64-segment bore. Assert success, solid/genus 1, and bored volume `V(ribbed) - Gon(64,14)*40`. |
| 32: chained keyway and bolt holes | Cut a `6 x 6 x 80` keyway at `(14,0,15)` and three radius-4, height-20, 24-segment bolts around radius 30, separated by 60°. Assert the final command succeeds and its result is solid with genus 4. No separate final-volume oracle is asserted. |

### Tree, history, and typed API fixtures — 38 checks

Sixteen checks assert that individual `Edit` commands succeed, in this order:

```text
cube a 2
cube b 2
union g a b
move g 9000 0 0
move a -9000 0 0
resize g 0.5
move a 1 0 0
undo
redo
undo
sphere s 1
difference nested g s
save <process-specific-path>.forge
delete nested
undo
redo
```

The other 22 checks inspect the resulting state:

| Case | Assertion |
| --- | --- |
| 1–2: group pivot | After `resize g 0.5`, child `a` has X bounds exactly `[-0.5,0.5]`; child `b` has X bounds exactly `[8999.5,9000.5]`. |
| 3: group rollback | After moving `a` and undoing it, `move g 10000 0 0` fails and restores the saved first vertex of `a`. |
| 4: failed-edit state | That failure preserves the entire tree view, history including redo, and active history length 6. |
| 5: collapsed resize | Group resize by one grid unit fails and preserves the tree view. This assertion does not compare every mesh coordinate. |
| 6: redo invalidation | After redo, undo, and a successful sphere creation, a further redo fails. |
| 7: nested Boolean | Difference of group `g` and the sphere has `Is_Solid` and volume `Near(1)`. |
| 8–9: invalid operands | Reject operands that are not siblings; separately reject duplicate operands. |
| 10: saved tree replay | Loading the saved document succeeds and reproduces exact tree and active-history views. This is not a direct equality comparison of every loaded mesh array. |
| 11: workspace export | Export command succeeds and creates the destination STL file. |
| 12–14: subtree history | Deleting `nested` leaves solid count zero; undo restores the saved tree view; redo deletes it again. |
| 15: absolute scale | Typed `Make_Cube(1000, Scale => 0.00001)`, then `Scale_Shape` to the same absolute scale, leaves the first vertex unchanged. |
| 16: typed sphere | `Make_Sphere(1, X => -5)` produces `Is_Solid`. |
| 17: save while undone | Undoing sphere creation and saving succeeds. |
| 18: active prefix | Loading that save reproduces the tree view and has total history length equal to the original session's active history length. |
| 19: typed export | Typed workspace export writes exactly 684 bytes. |
| 20: export and redo | Redo after export restores the sphere, showing that export preserved redo. |
| 21: operand order | Typed `Subtraction([Sphere_Name, N])` records the sphere as the group's first operand. |
| 22: empty export | After deleting both shapes, typed export raises `Invalid_Command` and the existing destination stays 684 bytes long. File contents are not compared byte-for-byte. |

### CLI integration fixtures — 13 checks

[tests/test_cli.sh](tests/test_cli.sh) is separate from the 209-check Ada
executable and is not currently invoked by CI's example round-trip step.

- Eight checks run `box base 4 2 3`, `summary`, `translate base 2 0 0`,
  `summary`, `undo`, `summary`. Output must contain `Solids: 1`, `Vertices:`,
  `Triangles:`, `24.0000000000`, `Valid Solid: Yes`, `History: 2`, `History: 1`,
  and `translate base 2 0 0`. These are substring checks over combined output,
  not a complete snapshot of every response.
- One check exports a `4 x 2 x 3` box: response includes `ok wrote 684 bytes`,
  the file exists with exactly 684 bytes, its decoded triangle count is 12,
  and the subsequent summary still contains `History: 1`.
- One check exports that box translated by X = 5, decodes all triangle
  vertices, and asserts 12 triangles and X extrema exactly 3 and 7.
- Two checks create `cube a 2` and `cube b 2 5 0 0 1`, export the workspace,
  union them, then summarize. Output contains `Objects: 3` and
  `Volume:  16.0000000000`.
- One check decodes the pre-union workspace export and asserts 24 triangles,
  exact size `84 + 50*24`, and X extrema -1 and 6.

Run the script from the repository root with `bash tests/test_cli.sh`. It uses
`alr run`; if both normal and debug executables exist, Alire may report
`Too many candidates found`. The recorded 13-check validation used the same
assertions with the freshly built `cli/bin/forge_cli` selected explicitly.
CI independently builds the CLI, loads `examples/bracket.forge`, exports
`base`, saves and reloads the document, queries `hole`, and checks that the
exported STL is nonempty. Those commands exercise integration but are not
included in either check count above.
