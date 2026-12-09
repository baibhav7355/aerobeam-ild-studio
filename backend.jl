module StructuralBackend

using LinearAlgebra

export Node2D, Element2D, Support2D, FrameModel2D, ILDTarget, ILDPoint, ILDResult
export create_beam_model, compute_ild, solve_frame_under_point_load, element_geometry
export parse_number_list, parse_int_list, parse_frame_nodes, parse_frame_elements, parse_frame_supports, resolve_load_path, calculate_influence_areas

"""
Represents a node in 2D space.
"""
struct Node2D
    id::Int
    x::Float64
    y::Float64
end

"""
Represents an Euler-Bernoulli / Timoshenko-compatible frame element.
id: element ID
node_start: ID of start node
node_end: ID of end node
A: cross-sectional area (m^2)
I: moment of inertia (m^4)
E: Young's Modulus (N/m^2 or consistent unit, e.g. kPa / GPa)
"""
struct Element2D
    id::Int
    node_start::Int
    node_end::Int
    A::Float64
    I::Float64
    E::Float64
end

"""
Represents support boundary conditions at a node.
rx: restrained in global X translation
ry: restrained in global Y translation
rz: restrained in global Z rotation
"""
struct Support2D
    node_id::Int
    rx::Bool
    ry::Bool
    rz::Bool
end

"""
Represents a complete 2D Frame model.
"""
struct FrameModel2D
    nodes::Vector{Node2D}
    elements::Vector{Element2D}
    supports::Vector{Support2D}
end

"""
Represents an ILD target query:
target_type:
  :Ry             -> Vertical reaction at target_id (node)
  :Rx             -> Horizontal reaction at target_id (node)
  :Mz             -> Moment reaction at target_id (node)
  :shear          -> Shear force in element target_id at position_ratio (0.0 to 1.0)
  :moment         -> Bending moment in element target_id at position_ratio (0.0 to 1.0)
  :axial          -> Axial force in element target_id at position_ratio (0.0 to 1.0)
"""
struct ILDTarget
    target_type::Symbol
    target_id::Int
    position_ratio::Float64
    name::String
end

"""
A single point along the load path with its ILD ordinate value.
"""
struct ILDPoint
    path_coord::Float64   # cumulative distance along deck / load path (m)
    x::Float64            # global X coordinate of the load (m)
    y::Float64            # global Y coordinate of the load (m)
    element_id::Int       # which element the load is on
    local_a::Float64      # distance from element start node (m)
    ordinate::Float64     # ILD ordinate value
end

struct ILDResult
    target::ILDTarget
    points::Vector{ILDPoint}
    max_positive::Float64
    max_negative::Float64
    max_pos_x::Float64
    max_neg_x::Float64
    pos_area::Float64
    neg_area::Float64
    unit_label::String
end

# --- PARSING AND UTILITY FUNCTIONS ---

function parse_number_list(str::AbstractString)
    items = Float64[]
    for token in split(replace(str, "," => " "), r"\s+")
        s = strip(token)
        if !isempty(s)
            val = tryparse(Float64, s)
            if val !== nothing
                push!(items, val)
            end
        end
    end
    return items
end

function parse_int_list(str::AbstractString)
    items = Int[]
    for token in split(replace(str, "," => " "), r"\s+")
        s = strip(token)
        if !isempty(s)
            val = tryparse(Int, s)
            if val !== nothing
                push!(items, val)
            end
        end
    end
    return items
end

function parse_frame_nodes(str::AbstractString)
    nodes = Node2D[]
    lines = split(str, "\n")
    for (line_num, raw_line) in enumerate(lines)
        line = strip(split(raw_line, "#")[1])
        if isempty(line)
            continue
        end
        parts = split(replace(line, "," => " "), r"\s+")
        filter!(!isempty, parts)
        if length(parts) < 3
            error("Node input line $(line_num) must have at least 3 values: ID, X, Y. Found: '$raw_line'")
        end
        id = parse(Int, parts[1])
        x = parse(Float64, parts[2])
        y = parse(Float64, parts[3])
        push!(nodes, Node2D(id, x, y))
    end
    if isempty(nodes)
        error("No valid nodes defined in frame node coordinates.")
    end
    return nodes
end

function parse_frame_elements(str::AbstractString; default_A=0.04, default_I=0.0008, default_E=2.0e11)
    elements = Element2D[]
    lines = split(str, "\n")
    for (line_num, raw_line) in enumerate(lines)
        line = strip(split(raw_line, "#")[1])
        if isempty(line)
            continue
        end
        parts = split(replace(line, "," => " "), r"\s+")
        filter!(!isempty, parts)
        if length(parts) < 3
            error("Element input line $(line_num) must have at least ID, StartNode, EndNode. Found: '$raw_line'")
        end
        id = parse(Int, parts[1])
        n_start = parse(Int, parts[2])
        n_end = parse(Int, parts[3])
        A = length(parts) >= 4 ? parse(Float64, parts[4]) : default_A
        I = length(parts) >= 5 ? parse(Float64, parts[5]) : default_I
        E = length(parts) >= 6 ? parse(Float64, parts[6]) : default_E
        push!(elements, Element2D(id, n_start, n_end, A, I, E))
    end
    if isempty(elements)
        error("No valid elements defined in element connectivity.")
    end
    return elements
end

function parse_frame_supports(str::AbstractString)
    supports = Support2D[]
    lines = split(str, "\n")
    for (line_num, raw_line) in enumerate(lines)
        line = strip(split(raw_line, "#")[1])
        if isempty(line)
            continue
        end
        parts = split(replace(line, "," => " "), r"\s+")
        filter!(!isempty, parts)
        if length(parts) < 4
            error("Support input line $(line_num) must have 4 values: NodeID, Rx, Ry, Rz (1 or 0). Found: '$raw_line'")
        end
        id = parse(Int, parts[1])
        rx = parts[2] in ("1", "true", "True", "T")
        ry = parts[3] in ("1", "true", "True", "T")
        rz = parts[4] in ("1", "true", "True", "T")
        push!(supports, Support2D(id, rx, ry, rz))
    end
    if isempty(supports)
        error("No supports specified. Structure must have boundary restraints to prevent rigid body motion.")
    end
    return supports
end

"""
Resolves the load path from user string.
Can be a sequence of Node IDs (e.g. '2, 3') or Element IDs (e.g. '2').
Returns a vector of Tuples: (element_id::Int, is_forward::Bool)
"""
function resolve_load_path(path_str::AbstractString, elements::Vector{Element2D})
    tokens = parse_int_list(path_str)
    if isempty(tokens)
        error("Load path is empty. Please specify connected node IDs or element IDs.")
    end

    elem_ids = [e.id for e in elements]
    
    # Case 1: Check if input matches existing element IDs directly
    if all(t -> t in elem_ids, tokens) && length(tokens) == 1
        return [(tokens[1], true)]
    end

    # Case 2: Interpret tokens as a sequence of connected node IDs: [N1, N2, N3, ...]
    path_segments = Tuple{Int, Bool}[]
    for i in 1:(length(tokens) - 1)
        n_a = tokens[i]
        n_b = tokens[i+1]
        
        # Look for element connecting n_a -> n_b
        fwd_idx = findfirst(e -> e.node_start == n_a && e.node_end == n_b, elements)
        if fwd_idx !== nothing
            push!(path_segments, (elements[fwd_idx].id, true))
            continue
        end

        # Look for reverse connecting n_b -> n_a
        rev_idx = findfirst(e -> e.node_start == n_b && e.node_end == n_a, elements)
        if rev_idx !== nothing
            push!(path_segments, (elements[rev_idx].id, false))
            continue
        end

        error("Load path nodes $(n_a) and $(n_b) are not connected by any single element in the model.")
    end

    if isempty(path_segments)
        # Maybe user entered element IDs separated by commas, e.g. "1, 2"
        if all(t -> t in elem_ids, tokens)
            return [(t, true) for t in tokens]
        else
            error("Could not resolve load path from '$path_str'. Please enter connected node IDs (e.g., '2, 3') or element IDs.")
        end
    end

    return path_segments
end

function calculate_influence_areas(points::Vector{ILDPoint})
    pos_area = 0.0
    neg_area = 0.0
    n = length(points)
    if n < 2
        return 0.0, 0.0
    end

    for i in 1:(n - 1)
        x1 = points[i].path_coord
        y1 = points[i].ordinate
        x2 = points[i+1].path_coord
        y2 = points[i+1].ordinate
        dx = x2 - x1
        if dx <= 0.0
            continue
        end

        if y1 >= 0.0 && y2 >= 0.0
            pos_area += 0.5 * (y1 + y2) * dx
        elseif y1 <= 0.0 && y2 <= 0.0
            neg_area += 0.5 * (y1 + y2) * dx
        else
            # Zero-crossing between x1 and x2
            # Linear interpolation for zero crossing: y1 + (y2 - y1) * t = 0 => t = -y1 / (y2 - y1)
            t = -y1 / (y2 - y1)
            dx1 = t * dx
            dx2 = (1.0 - t) * dx
            if y1 > 0.0
                pos_area += 0.5 * y1 * dx1
                neg_area += 0.5 * y2 * dx2
            else
                neg_area += 0.5 * y1 * dx1
                pos_area += 0.5 * y2 * dx2
            end
        end
    end

    return pos_area, neg_area
end

# --- DIRECT STIFFNESS ENGINE HELPERS ---

function element_geometry(elem::Element2D, nodes_dict::Dict{Int, Node2D})
    n1 = nodes_dict[elem.node_start]
    n2 = nodes_dict[elem.node_end]
    dx = n2.x - n1.x
    dy = n2.y - n1.y
    L = sqrt(dx^2 + dy^2)
    if L < 1e-9
        error("Element $(elem.id) has zero or near-zero length.")
    end
    c = dx / L
    s = dy / L
    return L, c, s
end

function element_local_stiffness(E::Float64, A::Float64, I::Float64, L::Float64)
    k = zeros(Float64, 6, 6)
    ea_l = E * A / L
    ei12_l3 = 12.0 * E * I / (L^3)
    ei6_l2  = 6.0 * E * I / (L^2)
    ei4_l   = 4.0 * E * I / L
    ei2_l   = 2.0 * E * I / L

    # Axial DOFs: 1 and 4
    k[1, 1] =  ea_l;  k[1, 4] = -ea_l
    k[4, 1] = -ea_l;  k[4, 4] =  ea_l

    # Bending & Shear DOFs: 2, 3, 5, 6
    k[2, 2] =  ei12_l3;  k[2, 3] =  ei6_l2;   k[2, 5] = -ei12_l3;  k[2, 6] =  ei6_l2
    k[3, 2] =  ei6_l2;   k[3, 3] =  ei4_l;    k[3, 5] = -ei6_l2;   k[3, 6] =  ei2_l
    k[5, 2] = -ei12_l3;  k[5, 3] = -ei6_l2;   k[5, 5] =  ei12_l3;  k[5, 6] = -ei6_l2
    k[6, 2] =  ei6_l2;   k[6, 3] =  ei2_l;    k[6, 5] = -ei6_l2;   k[6, 6] =  ei4_l

    return k
end

function transformation_matrix(c::Float64, s::Float64)
    T = zeros(Float64, 6, 6)
    T[1, 1] =  c;  T[1, 2] =  s
    T[2, 1] = -s;  T[2, 2] =  c
    T[3, 3] = 1.0

    T[4, 4] =  c;  T[4, 5] =  s
    T[5, 4] = -s;  T[5, 5] =  c
    T[6, 6] = 1.0
    return T
end

"""
Calculates Fixed-End Actions (forces exerted BY supports on element ends)
for a point load applied at distance `a` from the start node:
`Fx_global`, `Fy_global` are global force components.
Returns:
`f_fea_local`: 6-element vector in local coordinates
`f_eq_global`: 6-element equivalent nodal load vector in global coordinates
"""
function calculate_point_load_fea(elem::Element2D, L::Float64, c::Float64, s::Float64,
                                 a::Float64, Fx_glob::Float64, Fy_glob::Float64)
    # Clamp a to [0, L]
    a_clamped = clamp(a, 0.0, L)
    b = L - a_clamped

    # Project global force onto local axes
    # local x' along element (c, s)
    # local y' perpendicular (-s, c)
    Px_loc = Fx_glob * c + Fy_glob * s
    Py_loc = -Fx_glob * s + Fy_glob * c

    f_fea_local = zeros(Float64, 6)

    # Axial Fixed-End Actions
    f_fea_local[1] = -Px_loc * (b / L)
    f_fea_local[4] = -Px_loc * (a_clamped / L)

    # Transverse Fixed-End Actions (Shear & Moment)
    if L > 1e-9
        L2 = L * L
        L3 = L2 * L
        # End 1 (node start)
        f_fea_local[2] = -Py_loc * (b^2 * (3.0 * a_clamped + b)) / L3
        f_fea_local[3] = -Py_loc * (a_clamped * b^2) / L2

        # End 2 (node end)
        f_fea_local[5] = -Py_loc * (a_clamped^2 * (a_clamped + 3.0 * b)) / L3
        f_fea_local[6] =  Py_loc * (a_clamped^2 * b) / L2
    end

    # Equivalent Nodal Forces in local coordinates = - f_fea_local
    f_eq_local = -f_fea_local

    # Transform to global coordinates: F_eq_glob = T' * F_eq_local
    T = transformation_matrix(c, s)
    f_eq_global = T' * f_eq_local

    return f_fea_local, f_eq_global, Px_loc, Py_loc
end

"""
Assembles the global stiffness matrix and returns node indexing.
"""
function assemble_system(model::FrameModel2D)
    num_nodes = length(model.nodes)
    node_id_to_idx = Dict{Int, Int}(node.id => i for (i, node) in enumerate(model.nodes))
    nodes_dict = Dict{Int, Node2D}(node.id => node for node in model.nodes)

    total_dofs = 3 * num_nodes
    K_global = zeros(Float64, total_dofs, total_dofs)

    # Cache element matrices and transformations
    elem_cache = Dict{Int, NamedTuple}()

    for elem in model.elements
        L, c, s = element_geometry(elem, nodes_dict)
        k_loc = element_local_stiffness(elem.E, elem.A, elem.I, L)
        T = transformation_matrix(c, s)
        k_glob = T' * k_loc * T

        idx1 = node_id_to_idx[elem.node_start]
        idx2 = node_id_to_idx[elem.node_end]

        dofs = [
            3*idx1 - 2, 3*idx1 - 1, 3*idx1,
            3*idx2 - 2, 3*idx2 - 1, 3*idx2
        ]

        for i in 1:6, j in 1:6
            K_global[dofs[i], dofs[j]] += k_glob[i, j]
        end

        elem_cache[elem.id] = (L=L, c=c, s=s, k_loc=k_loc, T=T, dofs=dofs)
    end

    # Boundary conditions
    restrained_dofs = Int[]
    for sup in model.supports
        if !haskey(node_id_to_idx, sup.node_id)
            continue
        end
        n_idx = node_id_to_idx[sup.node_id]
        if sup.rx
            push!(restrained_dofs, 3*n_idx - 2)
        end
        if sup.ry
            push!(restrained_dofs, 3*n_idx - 1)
        end
        if sup.rz
            push!(restrained_dofs, 3*n_idx)
        end
    end
    unique!(sort!(restrained_dofs))

    free_dofs = setdiff(1:total_dofs, restrained_dofs)

    return K_global, free_dofs, restrained_dofs, node_id_to_idx, nodes_dict, elem_cache
end

"""
Solves the 2D frame for a downward vertical unit load (P = -1 in global Y)
placed on element `load_elem_id` at distance `a` from start node.
"""
function solve_frame_under_point_load(model::FrameModel2D,
                                      load_elem_id::Int,
                                      a::Float64,
                                      K_global::Matrix{Float64},
                                      free_dofs::Vector{Int},
                                      restrained_dofs::Vector{Int},
                                      node_id_to_idx::Dict{Int, Int},
                                      elem_cache::Dict{Int, NamedTuple})
    total_dofs = size(K_global, 1)
    F_global = zeros(Float64, total_dofs)

    # Unit load in global coordinates: Fx = 0, Fy = -1.0
    Fx_glob = 0.0
    Fy_glob = -1.0

    ec = elem_cache[load_elem_id]
    f_fea_local, f_eq_glob, Px_loc, Py_loc = calculate_point_load_fea(
        findfirst(e -> e.id == load_elem_id, model.elements) |> i -> model.elements[i],
        ec.L, ec.c, ec.s, a, Fx_glob, Fy_glob
    )

    # Apply equivalent nodal forces
    dofs = ec.dofs
    for i in 1:6
        F_global[dofs[i]] += f_eq_glob[i]
    end

    # Check stability
    if isempty(free_dofs)
        U = zeros(Float64, total_dofs)
    else
        K_ff = K_global[free_dofs, free_dofs]
        F_f = F_global[free_dofs]

        # Check condition and solve
        U_f = try
            F_fact = lu(K_ff)
            F_fact \ F_f
        catch e
            error("Structure is unstable (singular stiffness matrix: $(e)). Please check boundary conditions and member connectivity.")
        end
        U = zeros(Float64, total_dofs)
        U[free_dofs] = U_f
    end

    # Reactions at all DOFs: R = K*U - F_global
    R_reactions = K_global * U - F_global

    return U, R_reactions, f_fea_local, Px_loc, Py_loc
end

"""
Computes the internal force at element section `x_ratio` in [0, 1]
given the global displacement vector U and applied point load.
"""
function compute_section_forces(elem::Element2D,
                                ec::NamedTuple,
                                U::Vector{Float64},
                                is_load_on_elem::Bool,
                                a_load::Float64,
                                f_fea_local::Vector{Float64},
                                Px_loc::Float64,
                                Py_loc::Float64,
                                x_section::Float64)
    # Extract element global displacements
    u_glob = U[ec.dofs]
    # Local end displacements
    u_loc = ec.T * u_glob
    # Stiffness end forces
    f_stiff_loc = ec.k_loc * u_loc

    # True end forces = stiffness + FEA (if load on this element)
    f_true_loc = copy(f_stiff_loc)
    if is_load_on_elem
        f_true_loc .+= f_fea_local
    end

    # Forces acting on left end of beam segment (at x=0):
    N1 = f_true_loc[1]  # axial along +x'
    V1 = f_true_loc[2]  # shear along +y'
    M1 = f_true_loc[3]  # moment CCW

    # Section coordinate x along element
    x = clamp(x_section, 0.0, ec.L)

    # In-span load contribution if load is to the left of the section
    load_left = is_load_on_elem && (a_load < x)
    Px_eff = load_left ? Px_loc : 0.0
    Py_eff = load_left ? Py_loc : 0.0

    # Equilibrium of segment [0, x]:
    # Axial force (tension positive):
    # N(x) + N1 + Px_eff = 0 => N(x) = -N1 - Px_eff
    axial = -N1 - Px_eff

    # Shear force (standard beam convention: upward on left is positive):
    # V(x) = V1 + Py_eff
    shear = V1 + Py_eff

    # Bending moment (sagging positive: tension on bottom fiber):
    # Sum of moments about section x:
    # M(x) + M1 - V1*x - Py_eff*(x - a_load) = 0
    # => M(x) = V1*x - M1 + Py_eff*(x - a_load)
    moment = V1 * x - M1 + (load_left ? Py_loc * (x - a_load) : 0.0)

    return axial, shear, moment
end

"""
Generates the Influence Line Diagram (ILD) for a specified target
as a vertical unit load (P = 1 downward) traverses the load path.
Can accept either element IDs Vector{Int} or directed segments Vector{Tuple{Int, Bool}}.
"""
function compute_ild(model::FrameModel2D,
                     load_path_segments::Union{Vector{Int}, Vector{Tuple{Int, Bool}}},
                     target::ILDTarget;
                     steps_per_element::Int = 20)
    # Normalize segments to Vector{Tuple{Int, Bool}}
    segments = Tuple{Int, Bool}[]
    if eltype(load_path_segments) == Int
        for eid in load_path_segments
            push!(segments, (eid, true))
        end
    else
        segments = copy(load_path_segments)
    end

    # Assemble model
    K_global, free_dofs, restrained_dofs, node_id_to_idx, nodes_dict, elem_cache = assemble_system(model)

    # Check kinematic stability (rigid body mechanisms)
    if !isempty(free_dofs)
        K_ff_check = K_global[free_dofs, free_dofs]
        c_val = cond(K_ff_check)
        if isnan(c_val) || isinf(c_val) || c_val > 1e13
            error("Structure is kinematically unstable (rigid-body mechanism detected). Condition number: $(isnan(c_val) ? "NaN" : string(round(c_val, sigdigits=3))). Please check support restraints (prevent X, Y translations and rotations) and member connectivity.")
        end
    end

    points = ILDPoint[]
    cumulative_path = 0.0

    target_elem = nothing
    target_ec = nothing
    if target.target_type in (:shear, :moment, :axial)
        target_elem = findfirst(e -> e.id == target.target_id, model.elements) |> i -> model.elements[i]
        target_ec = elem_cache[target.target_id]
    end

    for (elem_id, is_forward) in segments
        elem_idx = findfirst(e -> e.id == elem_id, model.elements)
        if elem_idx === nothing
            error("Load path contains element ID $(elem_id) which is not in the model.")
        end
        elem = model.elements[elem_idx]
        ec = elem_cache[elem_id]
        L = ec.L
        n1 = nodes_dict[elem.node_start]
        n2 = nodes_dict[elem.node_end]

        # Discretize element along its length
        step_ratios = collect(range(0.0, 1.0, length = steps_per_element + 1))

        if elem_id == target.target_id && target.target_type == :shear
            # Insert points epsilon before and epsilon after section
            x_sec_ratio = target.position_ratio
            eps = 1e-4
            if x_sec_ratio - eps > 0.0
                push!(step_ratios, x_sec_ratio - eps)
            end
            if x_sec_ratio + eps < 1.0
                push!(step_ratios, x_sec_ratio + eps)
            end
            unique!(sort!(step_ratios))
        elseif elem_id == target.target_id && target.target_type == :moment
            # Insert the exact section ratio to capture peak
            push!(step_ratios, target.position_ratio)
            unique!(sort!(step_ratios))
        end

        # Reverse order if traversing in reverse
        traversal_ratios = is_forward ? step_ratios : reverse(step_ratios)

        for (idx_r, r) in enumerate(traversal_ratios)
            # Avoid duplicate point at exact boundary between elements if already recorded
            if !isempty(points) && idx_r == 1
                prev_p = points[end]
                # If current point matches previous coordinates within tolerance, skip duplicate
                cur_x = n1.x + r * (n2.x - n1.x)
                cur_y = n1.y + r * (n2.y - n1.y)
                if abs(prev_p.x - cur_x) < 1e-6 && abs(prev_p.y - cur_y) < 1e-6 && target.target_type != :shear
                    continue
                end
            end

            a = r * L
            # Global coordinates of moving load
            x_glob = n1.x + r * (n2.x - n1.x)
            y_glob = n1.y + r * (n2.y - n1.y)

            # Cumulative distance along the path
            dist_in_elem = is_forward ? a : (L - a)
            path_x = cumulative_path + dist_in_elem

            # Solve system
            U, R_reactions, f_fea_local, Px_loc, Py_loc = solve_frame_under_point_load(
                model, elem_id, a, K_global, free_dofs, restrained_dofs, node_id_to_idx, elem_cache
            )

            ordinate = 0.0

            if target.target_type == :Ry
                n_idx = node_id_to_idx[target.target_id]
                dof_ry = 3 * n_idx - 1
                ordinate = R_reactions[dof_ry]
            elseif target.target_type == :Rx
                n_idx = node_id_to_idx[target.target_id]
                dof_rx = 3 * n_idx - 2
                ordinate = R_reactions[dof_rx]
            elseif target.target_type == :Mz
                n_idx = node_id_to_idx[target.target_id]
                dof_mz = 3 * n_idx
                ordinate = R_reactions[dof_mz]
            elseif target.target_type in (:shear, :moment, :axial)
                is_on_target = (elem_id == target.target_id)
                x_target_sec = target.position_ratio * target_ec.L
                
                # If target element is active, use its FEA, else zero
                fea_loc_for_target = is_on_target ? f_fea_local : zeros(Float64, 6)
                px_for_target = is_on_target ? Px_loc : 0.0
                py_for_target = is_on_target ? Py_loc : 0.0

                ax, sh, mo = compute_section_forces(
                    target_elem, target_ec, U, is_on_target, a,
                    fea_loc_for_target, px_for_target, py_for_target, x_target_sec
                )

                if target.target_type == :shear
                    ordinate = sh
                elseif target.target_type == :moment
                    ordinate = mo
                elseif target.target_type == :axial
                    ordinate = ax
                end
            end

            # Clean tiny roundoff numbers
            if abs(ordinate) < 1e-12
                ordinate = 0.0
            end

            push!(points, ILDPoint(path_x, x_glob, y_glob, elem_id, a, ordinate))
        end

        cumulative_path += L
    end

    # Determine peak values
    ordinates = [p.ordinate for p in points]
    path_coords = [p.path_coord for p in points]

    max_pos = maximum(ordinates)
    min_neg = minimum(ordinates)

    max_pos_val = max_pos > 0.0 ? max_pos : 0.0
    max_neg_val = min_neg < 0.0 ? min_neg : 0.0

    pos_idx = argmax(ordinates)
    neg_idx = argmin(ordinates)

    # Compute positive and negative influence areas
    pos_area, neg_area = calculate_influence_areas(points)

    unit_lbl = target.target_type in (:Ry, :Rx, :shear, :axial) ? "kN / kN" : "kN·m / kN"

    return ILDResult(
        target,
        points,
        max_pos_val,
        max_neg_val,
        path_coords[pos_idx],
        path_coords[neg_idx],
        pos_area,
        neg_area,
        unit_lbl
    )
end

"""
Builds a FrameModel2D from standard Continuous Beam input parameters:
- `spans`: vector of span lengths, e.g. [6.0, 8.0, 6.0]
- `pins`: node indices with Pin support (1-based), e.g. [1]
- `rollers`: node indices with Roller support (1-based), e.g. [2, 3, 4]
- `fixed`: node indices with Fixed support (1-based), e.g. []
- `E`, `A`, `I`: section properties
"""
function create_beam_model(spans::Vector{Float64},
                           pins::Vector{Int},
                           rollers::Vector{Int},
                           fixed::Vector{Int} = Int[];
                           E::Float64 = 2.0e11,
                           A::Float64 = 0.01,
                           I::Float64 = 0.0001)
    if isempty(spans) || any(s -> s <= 0.0, spans)
        error("All span lengths must be strictly positive.")
    end

    num_spans = length(spans)
    num_nodes = num_spans + 1

    # Nodes along horizontal axis y = 0
    nodes = Node2D[]
    current_x = 0.0
    push!(nodes, Node2D(1, 0.0, 0.0))
    for i in 1:num_spans
        current_x += spans[i]
        push!(nodes, Node2D(i + 1, current_x, 0.0))
    end

    # Elements connecting consecutive nodes
    elements = Element2D[]
    for i in 1:num_spans
        push!(elements, Element2D(i, i, i + 1, A, I, E))
    end

    # Supports
    supports = Support2D[]
    for i in 1:num_nodes
        is_pin = i in pins
        is_roller = i in rollers
        is_fixed = i in fixed

        if is_fixed
            push!(supports, Support2D(i, true, true, true))
        elseif is_pin
            push!(supports, Support2D(i, true, true, false))
        elseif is_roller
            # If no node is restrained in X anywhere, pin the first support to ensure stability
            rx_val = false
            push!(supports, Support2D(i, rx_val, true, false))
        end
    end

    # Ensure horizontal stability for beam (at least one support restrained in X if vertical supports exist)
    has_rx = any(s -> s.rx, supports)
    if !has_rx && !isempty(supports)
        # Automatically make first support pinned in X to prevent rigid body drift
        first_sup_idx = 1
        supports[first_sup_idx] = Support2D(supports[first_sup_idx].node_id, true, supports[first_sup_idx].ry, supports[first_sup_idx].rz)
    end

    return FrameModel2D(nodes, elements, supports)
end

end # module
