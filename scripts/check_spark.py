"""Run the documented SPARK gates and reject silent losses of proof coverage."""

import argparse
from pathlib import Path
import re
import subprocess


ROOT = Path(__file__).resolve().parent.parent
UNITS = ["forge.ads", "forge-exact.ads", "forge-mesh.adb",
         "forge-primitives.adb", "forge-transform.adb"]
REQUIRED = {
    "Forge.Geometry.Cross", "Forge.Geometry.Dot", "Forge.Exact.Cross",
    "Forge.Mesh.Clear", "Forge.Mesh.Add_Vertex", "Forge.Mesh.Add_Triangle",
    "Forge.Mesh.Copy", "Forge.Mesh.Is_Watertight", "Forge.Mesh.Is_Solid",
    "Forge.Mesh.Normal", "Forge.Mesh.Volume", "Forge.Mesh.Bounds",
    "Forge.Primitives.Box", "Forge.Transform.Translate", "Forge.Transform.Scale",
    "Forge.Transform.Rotate", "Forge.Transform.Scale_About",
}
# These are explicit proof boundaries, described in SPARK.md. Adding another
# exclusion requires updating both this list and that document in review.
ALLOWED_SKIPS = {
    "Forge", "Forge.Length", "Forge.Normalized", "Forge.Exact",
    'Forge.Exact."+"', 'Forge.Exact."-"', "Forge.Exact.Crossing",
    "Forge.Exact.Dot", "Forge.Exact.Fits", "Forge.Exact.High",
    "Forge.Exact.Side", "Forge.Exact.Sign", "Forge.Exact.Steps",
    "Forge.Exact.To_Point", "Forge.Exact.To_Scalar", "Forge.Exact.To_Vec3",
    "Forge.Exact.To_Wide", "Forge.Primitives.Cylinder", "Forge.Primitives.Sphere",
    "Forge.Transform.Rotation_Factors", "Forge.Transform.Rescaled_Point",
}


def check_coverage(report):
    proved = set(re.findall(r"^  (.+?) at .+ and proved \(", report, re.MULTILINE))
    skipped = set(re.findall(r"^  (.+?) at .+ skipped;", report, re.MULTILINE))
    missing = REQUIRED - proved
    unexpected = skipped - ALLOWED_SKIPS
    assumptions = sum(map(int, re.findall(r"(\d+) pragma Assume statements", report)))
    if missing or unexpected or assumptions:
        raise RuntimeError(
            "SPARK coverage changed: missing proofs=" + repr(sorted(missing))
            + "; unexpected exclusions=" + repr(sorted(unexpected))
            + "; Assume statements=" + str(assumptions))
    print(f"Proof coverage checked: {len(REQUIRED)} required operations.", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--gnatprove", default="gnatprove")
    args = parser.parse_args()
    base = [args.gnatprove, "-P", "forge.gpr", "--checks-as-errors=on", "-j4"]
    subprocess.run(base + ["--mode=flow", "--subdirs=spark-flow"], cwd=ROOT, check=True)
    subprocess.run(base + ["-u", *UNITS, "--mode=all", "--level=2", "--timeout=15",
                           "--warnings=error", "--subdirs=spark-proof"], cwd=ROOT, check=True)
    report = ROOT / "obj" / "spark-proof" / "gnatprove" / "gnatprove.out"
    check_coverage(report.read_text())


if __name__ == "__main__":
    main()
