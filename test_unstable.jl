include("backend.jl")
using .StructuralBackend

nodes = parse_frame_nodes("1, 0.0, 0.0\n2, 0.0, 4.0\n3, 6.0, 4.0\n4, 6.0, 0.0")
elems = parse_frame_elements("1, 1, 2\n2, 2, 3\n3, 4, 3")
sups = parse_frame_supports("1, 0, 0, 0\n4, 0, 0, 0")
model = FrameModel2D(nodes, elems, sups)

try
    compute_ild(model, [2], ILDTarget(:moment, 2, 0.5, "M"))
catch e
    println("SUCCESSFULLY CAUGHT: ", e.msg)
end
