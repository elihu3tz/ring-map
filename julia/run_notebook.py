"""Execute only the repository's Julia notebook with a registered IJulia kernel."""
import argparse
import os
from pathlib import Path

import nbformat
from nbclient import NotebookClient
from jupyter_client.kernelspec import KernelSpecManager

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    root, output = args.root.resolve(), args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    project_arg = f"--project={root / 'julia'}"
    kernels = KernelSpecManager().get_all_specs()
    matches = [(name, item["spec"]) for name, item in kernels.items()
               if item["spec"].get("language") == "julia"
               and item["spec"].get("display_name", "").startswith("Ring map Julia")
               and project_arg in item["spec"].get("argv", [])]
    if len(matches) != 1:
        raise RuntimeError("Expected exactly one IJulia kernel for this Julia project")
    kernel, spec = matches[0]
    source = root / "notebooks" / "atzmoni_equivalence_pipeline.ipynb"
    nb = nbformat.read(source, as_version=4)
    nbformat.validate(nb)
    if nb.metadata.kernelspec.language != "julia":
        raise ValueError("Expected Julia notebook")
    nb.metadata.kernelspec = {"name": kernel, "display_name": spec["display_name"], "language": "julia"}
    os.environ["OUTPUT_DIR"] = str(output)
    client = NotebookClient(nb, timeout=600, kernel_name=kernel, allow_errors=False,
                            resources={"metadata": {"path": str(source.parent)}})
    client.execute()
    executed = output / "atzmoni_equivalence_pipeline.executed.ipynb"
    nbformat.validate(nb)
    nbformat.write(nb, executed)
    print(executed)

if __name__ == "__main__":
    main()
