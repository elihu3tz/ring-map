module AtzmoniEquivalence

using LinearAlgebra: dot
using Statistics: mean
using Printf: @sprintf
import HDF5
import JSON

export run_all, export_package

# 1: Continuous gate and clock scaling model.
const V = factorial(6)
const A = (5/12, 1/6, 5/12)
const C = (4/15, 1/3, 2/5)
const B = (1/30, 9/10, 1/15)
const E = (2/15, 2/3, 1/5)
const Fv = (7/24, 11/30, 41/120)
const G = (13/40, 4/15, 49/120)
const H = (3/8, 3/10, 13/40)
const I = (5/24, 2/5, 47/120)
d_of_t(t) = 12.0 / t
hand(t) = (0.0, 1.0 / d_of_t(t), 0.0)
const D = hand(12.0)
const HAND_CELLS = [("NAND/NOT", "U"), ("H/NOT", "U"), ("TOF/NOT", "U")]
@assert length(HAND_CELLS) == 3
L(x) = ((1-x)*(1-2*x), 4*x*(1-x), x*(2*x-1))
function interp(v0, vU, v1, x)
    l0, lU, l1 = L(x)
    return ntuple(i -> l0*v0[i] + lU*vU[i] + l1*v1[i], 3)
end
nand_and(x) = interp(A, B, C, x)
nand_or(x) = nand_and(1-x)
nand_not(x) = interp(A, D, A, x)
h_and(x) = interp(E, B, E, x)
h_or(x) = h_and(x)
h_not(x) = interp(D, D, D, x)
tof_and(x) = interp(Fv, B, G, x)
tof_or(x) = interp(H, B, I, x)
tof_not(x) = interp(C, D, reverse(C), x)
const GATE_NAMES = ["NAND/AND", "NAND/OR", "NAND/NOT", "H/AND", "H/OR", "H/NOT", "TOF/AND", "TOF/OR", "TOF/NOT"]
const GATES = Dict(zip(GATE_NAMES, [nand_and, nand_or, nand_not, h_and, h_or, h_not, tof_and, tof_or, tof_not]))
const X = Dict("0"=>0.0, "U"=>0.5, "1"=>1.0)
const FREE = [(g,x) for g in GATE_NAMES for x in ("0", "U", "1") if !((g,x) in HAND_CELLS)]
@assert length(FREE) == 24 == factorial(4)
scaled(v,t) = map(c -> c/d_of_t(t), v)
function clock(t)
    h,r = divrem(round(Int, t*3600), 3600)
    m,s = divrem(r,60)
    return @sprintf("%02d:%02d:%02d", h == 0 ? 12 : h, m, s)
end
function circuit(chain, x0, t)
    x = Float64(x0)
    out = Tuple{String,Float64,NTuple{3,Float64}}[]
    for name in chain
        v = GATES[name](x)
        push!(out, (name, x, scaled(v,t)))
        x = v[2] # unscaled U weight, as in the original Python
    end
    return out
end
function run_circuit_and_print_results(chain, x0, t)
    println("\nContinuous circuit at $(clock(t)) (next x = U weight):")
    for (name,x,v) in circuit(chain,x0,t)
        println("  $name x=$x -> $v  sum=$(sum(v))")
    end
end
function print_time_summary(t)
    d = d_of_t(t)
    println("\n$(clock(t))  d=$d  divisor=$(V*d)  K=$(d*d)  hand=$(hand(t))")
    println("  24 free cells, sum each = $(1/d):")
    for (g,x) in FREE[1:6]
        println("    $g x=$x: $(scaled(GATES[g](X[x]),t))")
    end
    println("    ...")
end

# 2: Complex phasor interpolation. Julia's im is Python's 1j.
create_phasor(magnitude, frequency, phase, t) = magnitude * exp(im*(frequency*t + phase))
L_complex(x) = L(x)
interp_complex(v0,vU,v1,x) = interp(v0,vU,v1,x)

# 3: Relational address model and HDF5 store.
const U_INT = -1
const ZERO = 0
const ONE = 1
const ROLE_NAMES = ("S", "R", "I", "M")
const VECTOR_NAMES = ("n", "j", "epsilon", "eta", "alpha", "seq", "slot")
function refine_role(current::Integer, new_value::Integer)
    if current == U_INT
        new_value in (ZERO, ONE) || throw(ArgumentError("new_value must be 0 or 1"))
        return new_value
    elseif current == new_value
        return current
    end
    throw(ArgumentError("Non-monotonic role conflict: $current -> $new_value"))
end
struct RoleVector
    S::Int
    R::Int
    I::Int
    M::Int
end
as_array(v::RoleVector) = Int8[v.S,v.R,v.I,v.M]
struct AddressVector
    n::Float64
    j::Float64
    epsilon::Float64
    eta::Float64
    alpha::Float64
    seq::Float64
    slot::Float64
end
as_array(v::AddressVector) = Float64[v.n,v.j,v.epsilon,v.eta,v.alpha,v.seq,v.slot]
struct RelativeAddress
    class_id::String
    center_id::String
    charge_sign::Int
    charge_magnitude::Float64
    orientation::Vector{Float64}
end
Base.@kwdef mutable struct RouterConfig
    structural_mask::Vector{Bool}
    metric_G::Matrix{Float64}
    orthogonality_tol::Float64 = 1e-9
    min_similarity::Float64 = 0.0
    require_same_domain::Bool = true
    require_opposite_charge::Bool = false
end
weighted_inner(a,b,G) = Float64(dot(a,G*b))
metric_norm(a,G) = sqrt(max(weighted_inner(a,a,G),0.0))
function multidim_orthogonal(a,b,G,tol)
    na,nb = metric_norm(a,G),metric_norm(b,G)
    (na == 0.0 || nb == 0.0) && return false
    return abs(weighted_inner(a,b,G))/(na*nb) <= tol
end
function structural_similarity(a::AddressVector,b::AddressVector,mask)
    length(mask) == 7 || throw(ArgumentError("mask must have 7 entries"))
    va,vb = as_array(a),as_array(b)
    idxs = findall(x -> !iszero(x),mask)
    isempty(idxs) && return 1.0
    # Python indices 1,2,3,4 become Julia indices 2,3,4,5.
    return mean(i in (2,3,4,5) ? Float64(va[i]==vb[i]) : 1/(1+abs(va[i]-vb[i])) for i in idxs)
end
json_bytes(x) = Vector{UInt8}(codeunits(JSON.json(collect(x))))
struct H5RelationalStore
    path::String
end
function initialize(store::H5RelationalStore)
    HDF5.h5open(store.path,"cw") do h5
        HDF5.attrs(h5)["schema"] = "relational-address-v1"
        for name in ("records","classes","centers","routes")
            if !haskey(h5,name)
                close(HDF5.create_group(h5,name))
            end
        end
    end
end
# Preserve HDF5 path semantics of the original IDs, including c:1/6.
function with_replaced_group(f, parent, path::AbstractString)
    parts = split(path,'/'; keepempty=false)
    isempty(parts) && throw(ArgumentError("empty group path"))
    function descend(root,i)
        name = parts[i]
        if i == length(parts)
            haskey(root,name) && HDF5.delete_object(root,name)
            g = HDF5.create_group(root,name)
            try
                return f(g)
            finally
                close(g)
            end
        end
        g = haskey(root,name) ? root[name] : HDF5.create_group(root,name)
        try
            return descend(g,i+1)
        finally
            close(g)
        end
    end
    descend(parent,1)
end
function put_center(store::H5RelationalStore,center_id::String,value::Real,role::RoleVector,orientation_dim::Integer)
    HDF5.h5open(store.path,"r+") do h5
        root = h5["centers"]
        try
            with_replaced_group(root,center_id) do g
                a = HDF5.attrs(g)
                a["value"] = Float64(value)
                a["binding_state"] = "unbound"
                a["orientation_dim"] = Int(orientation_dim)
                g["role"] = as_array(role)
            end
        finally
            close(root)
        end
    end
end
function put_record(store::H5RelationalStore,rid::String,oid::String,domain_tag::String,vector::AddressVector,roles,reladdr::RelativeAddress;hash_valid::Bool=true)
    # The original function accepts roles but does not store them.
    HDF5.h5open(store.path,"r+") do h5
        root = h5["records"]
        try
            with_replaced_group(root,rid) do g
                a = HDF5.attrs(g)
                a["OID"] = oid
                a["domain_tag"] = domain_tag
                a["hash_valid"] = UInt8(hash_valid)
                a["class_id"] = reladdr.class_id
                a["center_id"] = reladdr.center_id
                a["charge_sign"] = Int8(reladdr.charge_sign)
                a["charge_magnitude"] = Float64(reladdr.charge_magnitude)
                g["vector"] = as_array(vector)
                g["orientation"] = reladdr.orientation
            end
        finally
            close(root)
        end
    end
end
function run_all(;output_dir=get(ENV,"OUTPUT_DIR","equivalence_output"))
    println("=== [STEP 1] Continuous Gate & Clock Scaling Model ===")
    for t in (2.0,4.0,8.0,12.0)
        print_time_summary(t)
    end
    run_circuit_and_print_results(["NAND/NOT","NAND/AND","TOF/NOT","H/AND","NAND/OR"],1/3,4.0)
    println("\n=== [STEP 2] Complex Phasor Interpolation ===")
    phasor = create_phasor(1.0,pi,24,24)
    println("Phasor at t=24: ",complex(round(real(phasor);digits=4), round(imag(phasor);digits=4)))
    v = interp_complex(complex.(A),complex.(B),complex.(A),0.5+0.1im)
    println("Interpolated complex vector: ",v)
    println("\n=== [STEP 3] Relational Address Router & HDF5 Store ===")
    mkpath(output_dir)
    path = abspath(joinpath(output_dir,"relational_router_demo.h5"))
    store = H5RelationalStore(path)
    initialize(store)
    put_center(store,"c:1/6",1/6,RoleVector(0,U_INT,1,0),4)
    println("HDF5 Relational Store initialized at: $path")
    return (h5_path=path, phasor=phasor, interpolated=v, free_cells=length(FREE))
end

# Local replacement for the Apps Script exporter; no Drive credentials required.
const CSH_WRAPPER = raw"""#!/bin/csh -f
cd "$0:h"
setenv OUTPUT_DIR equivalence_output
which julia >& /dev/null
if ($status != 0) then
    echo "[CSH ERROR] Julia not found in PATH."
    exit 1
endif
julia run_pipeline.jl
set EXIT_CODE = $status
exit $EXIT_CODE
"""
function notebook_json(source::String; kernel_name="julia-$(VERSION.major).$(VERSION.minor)")
    definitions = first(split(source,"\n# CLI ENTRY POINT\n";limit=2))
    cell(code) = Dict("cell_type"=>"code","metadata"=>Dict(),"execution_count"=>nothing,"outputs"=>[],"source"=>code)
    nb = Dict("nbformat"=>4,"nbformat_minor"=>4,
        "metadata"=>Dict("kernelspec"=>Dict("name"=>kernel_name,"display_name"=>"Julia $(VERSION.major).$(VERSION.minor)","language"=>"julia"),"language_info"=>Dict("name"=>"julia","file_extension"=>".jl","version"=>string(VERSION))),
        "cells"=>[Dict("cell_type"=>"markdown","metadata"=>Dict(),"source"=>"# Atzmoni equivalence pipeline (Julia)\nRun in an IJulia kernel. Install HDF5 and JSON in the active environment."),
                   cell(definitions),cell("REPORTS = AtzmoniEquivalence.run_all()")])
    return JSON.json(nb,2)
end
function export_package(;folder="Colab_CShell_Runs",source_path=joinpath(@__DIR__,"run_pipeline.jl"),kernel_name="julia-$(VERSION.major).$(VERSION.minor)")
    source = read(source_path,String)
    mkpath(folder)
    script = joinpath(folder,"run_pipeline.jl")
    wrapper = joinpath(folder,"run_pipeline.csh")
    notebook = joinpath(folder,"atzmoni_equivalence_pipeline.ipynb")
    write(script,source)
    write(wrapper,CSH_WRAPPER)
    chmod(wrapper,0o755)
    write(notebook,notebook_json(source;kernel_name=kernel_name))
    return (folder=abspath(folder),script=abspath(script),wrapper=abspath(wrapper),notebook=abspath(notebook))
end
end # module

# CLI ENTRY POINT
if abspath(PROGRAM_FILE) == abspath(@__FILE__)
    if "--export" in ARGS
        println(AtzmoniEquivalence.export_package())
    else
        AtzmoniEquivalence.run_all()
    end
end
