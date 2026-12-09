using Pkg
Pkg.activate(".")

include("backend.jl")
using .StructuralBackend
include("plotting.jl")
using .StructuralPlotting

println("Testing Two-Span Continuous Beam...")
# 2 spans: 6m and 6m. Nodes: 1 (x=0), 2 (x=6), 3 (x=12).
spans = [6.0, 6.0]
pins = [1]
rollers = [2, 3]
fixed = Int[]
beam = create_beam_model(spans, pins, rollers)

# Test 1: ILD for Reaction at Node 1
target_r1 = ILDTarget(:Ry, 1, 0.0, "Reaction Ry at Node 1")
res_r1 = compute_ild(beam, [1, 2], target_r1; steps_per_element=10)

println("Target: ", res_r1.target.name)
println("Max (+): ", res_r1.max_positive, " at x = ", res_r1.max_pos_x)
println("Max (-): ", res_r1.max_negative, " at x = ", res_r1.max_neg_x)
println("Points count: ", length(res_r1.points))
# For 2-span beam, Ry at 1 should be 1.0 at x=0
@assert isapprox(res_r1.points[1].ordinate, 1.0, atol=1e-3) "Reaction Ry at Node 1 should be 1.0 when load is at x=0"

# Test 2: ILD for Shear at mid of Span 1 (elem 1 at 0.5)
target_v1 = ILDTarget(:shear, 1, 0.5, "Shear at Span 1 (x=3.0m)")
res_v1 = compute_ild(beam, [1, 2], target_v1; steps_per_element=10)
println("Target: ", res_v1.target.name)
println("Max (+): ", res_v1.max_positive, " at x = ", res_v1.max_pos_x)
println("Max (-): ", res_v1.max_negative, " at x = ", res_v1.max_neg_x)

# Test 3: ILD for Moment at mid of Span 1 (elem 1 at 0.5)
target_m1 = ILDTarget(:moment, 1, 0.5, "Moment at Span 1 (x=3.0m)")
res_m1 = compute_ild(beam, [1, 2], target_m1; steps_per_element=10)
println("Target: ", res_m1.target.name)
println("Max (+): ", res_m1.max_positive, " at x = ", res_m1.max_pos_x)
println("Max (-): ", res_m1.max_negative, " at x = ", res_m1.max_neg_x)

# Test 4: 2D Portal Frame
println("\nTesting 2D Portal Frame...")
# Nodes: 1 (0, 0), 2 (0, 4), 3 (6, 4), 4 (6, 0)
nodes = [
    Node2D(1, 0.0, 0.0),
    Node2D(2, 0.0, 4.0),
    Node2D(3, 6.0, 4.0),
    Node2D(4, 6.0, 0.0)
]
# Elements: 1 (1->2), 2 (2->3, girder), 3 (4->3 or 3->4)
elements = [
    Element2D(1, 1, 2, 0.05, 0.001, 2.0e11),
    Element2D(2, 2, 3, 0.05, 0.001, 2.0e11),
    Element2D(3, 4, 3, 0.05, 0.001, 2.0e11)
]
# Supports: fixed at 1 and 4
supports = [
    Support2D(1, true, true, true),
    Support2D(4, true, true, true)
]
frame = FrameModel2D(nodes, elements, supports)
load_path = [2] # unit load traverses the girder (elem 2)

target_frame_m = ILDTarget(:moment, 2, 0.5, "Bending Moment at Girder Midspan")
res_frame_m = compute_ild(frame, load_path, target_frame_m; steps_per_element=10)
println("Frame Target: ", res_frame_m.target.name)
println("Max (+): ", res_frame_m.max_positive, " at x = ", res_frame_m.max_pos_x)
println("Max (-): ", res_frame_m.max_negative, " at x = ", res_frame_m.max_neg_x)

println("\nTesting Plot Generation...")
p1 = plot_structural_model(frame, target_frame_m, load_path)
p2 = plot_ild_diagram(res_frame_m)
println("Plots generated successfully!")
