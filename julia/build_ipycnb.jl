# IPYCNB v1: data-only execution receipt; does not deserialize executable code.
using SHA
import JSON
import HDF5

digest(path) = open(io -> bytes2hex(sha256(io)), path)
cell_source(c) = c["source"] isa AbstractString ? c["source"] : join(c["source"])
function build_receipt(source_path, output_dir)
    executed = joinpath(output_dir, "atzmoni_equivalence_pipeline.executed.ipynb")
    h5 = joinpath(output_dir, "relational_router_demo.h5")
    tests = joinpath(output_dir, "julia-tests.log")
    all(isfile, (source_path, executed, h5, tests)) || error("Required run outputs missing")
    src = JSON.parsefile(source_path)
    out = JSON.parsefile(executed)
    src["nbformat"] == out["nbformat"] == 4 || error("Expected notebook format 4")
    out["metadata"]["kernelspec"]["language"] == "julia" || error("Not Julia kernel")
    sc, ec = src["cells"], out["cells"]
    length(sc) == length(ec) || error("Cell count changed")
    cells = []
    for (i,(a,b)) in enumerate(zip(sc,ec))
        a["cell_type"] == b["cell_type"] && cell_source(a) == cell_source(b) || error("Cell source changed")
        if b["cell_type"] == "code"
            b["execution_count"] isa Integer || error("Unexecuted cell")
            outputs = get(b,"outputs",[])
            any(x -> get(x,"output_type","") == "error", outputs) && error("Notebook contains an error")
            push!(cells, Dict("index"=>i,"execution_count"=>b["execution_count"],"output_count"=>length(outputs)))
        end
    end
    isempty(cells) && error("No executed code cells")
    HDF5.h5open(h5,"r") do f
        HDF5.attrs(f)["schema"] == "relational-address-v1" || error("Unexpected HDF5 schema")
        g = f["centers/c:1/6"]
        try
            read(g["role"]) == Int8[0,-1,1,0] || error("Unexpected HDF5 role")
        finally
            close(g)
        end
    end
    files = [Dict("name"=>basename(p),"sha256"=>digest(p),"bytes"=>filesize(p)) for p in (executed,h5,tests)]
    manifest = joinpath(output_dir,"Manifest.toml")
    isfile(manifest) && push!(files, Dict("name"=>"Manifest.toml","sha256"=>digest(manifest),"bytes"=>filesize(manifest)))
    result = Dict("format"=>"ring-map/ipycnb","version"=>1,"status"=>"notebook_executed",
        "source"=>Dict("name"=>basename(source_path),"sha256"=>digest(source_path)),
        "julia_version"=>string(VERSION),"kernel"=>out["metadata"]["kernelspec"],
        "kernel_language_info"=>get(out["metadata"],"language_info",Dict()),
        "git_commit"=>get(ENV,"GITHUB_SHA",nothing),"github_run_id"=>get(ENV,"GITHUB_RUN_ID",nothing),
        "github_run_attempt"=>get(ENV,"GITHUB_RUN_ATTEMPT",nothing),
        "cells"=>cells,"artifacts"=>files)
    dest = joinpath(output_dir,"atzmoni_equivalence_pipeline.ipycnb")
    write(dest,JSON.json(result,2)*"\n")
    return dest
end
if abspath(PROGRAM_FILE) == abspath(@__FILE__)
    length(ARGS) == 2 || error("Usage: build_ipycnb.jl SOURCE_NOTEBOOK OUTPUT_DIR")
    println(build_receipt(ARGS...))
end
