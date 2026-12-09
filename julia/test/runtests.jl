using Test
import HDF5
import JSON
import LinearAlgebra
include(joinpath(@__DIR__, "..", "run_pipeline.jl"))
const M = AtzmoniEquivalence

@testset "Notebook source synchronization" begin
    root = joinpath(@__DIR__, "..", "..")
    src = read(joinpath(root, "julia", "run_pipeline.jl"), String)
    nb = JSON.parsefile(joinpath(root, "notebooks", "atzmoni_equivalence_pipeline.ipynb"))
    @test nb["metadata"]["kernelspec"]["language"] == "julia"
    @test nb["cells"][2]["source"] == first(split(src, "\n# CLI ENTRY POINT\n"; limit=2))
    @test nb["cells"][3]["source"] == "REPORTS = AtzmoniEquivalence.run_all()"
end

@testset "Gate and clock model" begin
    @test M.V == 720
    @test length(M.FREE) == 24
    @test length(M.HAND_CELLS) == 3
    @test M.clock(4.0) == "04:00:00"
    @test M.nand_and(0.0) == M.A
    @test M.nand_and(0.5) == M.B
    @test M.nand_and(1.0) == M.C
    @test M.tof_not(1.0) == reverse(M.C)
    for (g,x) in M.FREE, t in (2.,4.,8.,12.)
        @test sum(M.scaled(M.GATES[g](M.X[x]),t)) ≈ t/12
    end
    chain = M.circuit(["NAND/NOT","NAND/AND"],1/3,4.)
    @test length(chain) == 2
    @test chain[2][2] ≈ M.nand_not(1/3)[2]
end

@testset "Complex interpolation and relational vectors" begin
    @test M.create_phasor(2,pi,0,1) ≈ -2+0im
    @test M.interp_complex(complex.(M.A),complex.(M.B),complex.(M.A),0.5+0im) == complex.(M.B)
    @test M.refine_role(-1,0) == 0
    @test M.refine_role(1,1) == 1
    @test_throws ArgumentError M.refine_role(0,1)
    a = M.AddressVector(1,2,3,4,5,6,7)
    b = M.AddressVector(2,3,3,4,5,6,7)
    @test M.structural_similarity(a,b,[true,true,false,false,false,false,false]) ≈ 0.25
    @test M.structural_similarity(a,b,falses(7)) == 1
    G = Matrix{Float64}(LinearAlgebra.I,2,2)
    @test M.multidim_orthogonal([1.,0.],[0.,1.],G,1e-9)
    @test !M.multidim_orthogonal([0.,0.],[0.,1.],G,1e-9)
end

@testset "HDF5 round trip" begin
    mktempdir() do d
        result = M.run_all(output_dir=d)
        @test result.free_cells == 24
        @test isfile(result.h5_path)
        HDF5.h5open(result.h5_path,"r") do f
            @test HDF5.attrs(f)["schema"] == "relational-address-v1"
            @test all(k -> haskey(f,k), ("records","classes","centers","routes"))
            g = f["centers/c:1/6"]
            try
                @test read(g["role"]) == Int8[0,-1,1,0]
                @test HDF5.attrs(g)["value"] ≈ 1/6
            finally
                close(g)
            end
        end
        # A repeated run should replace the same demo center only.
        @test M.run_all(output_dir=d).h5_path == result.h5_path
    end
end
