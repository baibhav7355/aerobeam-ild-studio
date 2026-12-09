module StructuralPlotting

using PlotlyBase
using ..StructuralBackend

export plot_structural_model, plot_ild_diagram, create_empty_figure

"""
Creates a clean, styled empty figure when an error occurs or no data is available.
"""
function create_empty_figure(message::String = "No data to display")
    layout = Layout(
        xaxis = attr(showgrid=false, zeroline=false, showticklabels=false),
        yaxis = attr(showgrid=false, zeroline=false, showticklabels=false),
        annotations = [
            attr(
                text = "<b>" * message * "</b>",
                xref = "paper", yref = "paper",
                x = 0.5, y = 0.5,
                showarrow = false,
                font = attr(size = 14, color = "#e74c3c", family = "Segoe UI, -apple-system, sans-serif")
            )
        ],
        plot_bgcolor = "#f8f9fa",
        paper_bgcolor = "#ffffff",
        margin = attr(l = 30, r = 30, t = 40, b = 30)
    )
    return Plot(AbstractTrace[], layout)
end

"""
Generates the Structural Model Plot showing geometry, elements, nodes, supports,
load path, and highlighting the target element/node.
"""
function plot_structural_model(model::FrameModel2D,
                               target::ILDTarget,
                               load_path_input::Union{Vector{Int}, Vector{Tuple{Int, Bool}}})
    load_path_elem_ids = if eltype(load_path_input) == Int
        load_path_input
    else
        [seg[1] for seg in load_path_input]
    end
    nodes_dict = Dict{Int, Node2D}(node.id => node for node in model.nodes)
    traces = AbstractTrace[]

    # Calculate bounding box for nice margins
    xs = [n.x for n in model.nodes]
    ys = [n.y for n in model.nodes]
    min_x, max_x = minimum(xs), maximum(xs)
    min_y, max_y = minimum(ys), maximum(ys)
    dx = max(max_x - min_x, 1.0)
    dy = max(max_y - min_y, 1.0)
    pad_x = 0.12 * dx
    pad_y = max(0.25 * dy, 0.6)

    # 1. Structural Elements (Non-target and Non-load-path or base elements)
    elem_x = Union{Float64, Nothing}[]
    elem_y = Union{Float64, Nothing}[]
    for elem in model.elements
        n1 = nodes_dict[elem.node_start]
        n2 = nodes_dict[elem.node_end]
        push!(elem_x, n1.x, n2.x, nothing)
        push!(elem_y, n1.y, n2.y, nothing)
    end

    push!(traces, scatter(
        x = elem_x,
        y = elem_y,
        mode = "lines",
        line = attr(color = "#34495e", width = 5),
        name = "Frame Elements",
        hoverinfo = "none"
    ))

    # 2. Highlight Load Path elements (deck corridor)
    lp_x = Union{Float64, Nothing}[]
    lp_y = Union{Float64, Nothing}[]
    for eid in load_path_elem_ids
        elem_idx = findfirst(e -> e.id == eid, model.elements)
        if elem_idx !== nothing
            elem = model.elements[elem_idx]
            n1 = nodes_dict[elem.node_start]
            n2 = nodes_dict[elem.node_end]
            push!(lp_x, n1.x, n2.x, nothing)
            push!(lp_y, n1.y, n2.y, nothing)
        end
    end
    if !isempty(lp_x)
        push!(traces, scatter(
            x = lp_x,
            y = lp_y,
            mode = "lines",
            line = attr(color = "#3498db", width = 3, dash = "dot"),
            name = "Load Path (Moving Deck)",
            hoverinfo = "none"
        ))
    end

    # 3. Highlight Target Element (if internal force target)
    if target.target_type in (:shear, :moment, :axial)
        elem_idx = findfirst(e -> e.id == target.target_id, model.elements)
        if elem_idx !== nothing
            elem = model.elements[elem_idx]
            n1 = nodes_dict[elem.node_start]
            n2 = nodes_dict[elem.node_end]
            push!(traces, scatter(
                x = [n1.x, n2.x],
                y = [n1.y, n2.y],
                mode = "lines",
                line = attr(color = "#e67e22", width = 8),
                name = "Target Element $(elem.id)",
                hoverinfo = "name"
            ))

            # Mark target section location
            sec_x = n1.x + target.position_ratio * (n2.x - n1.x)
            sec_y = n1.y + target.position_ratio * (n2.y - n1.y)
            dx = n2.x - n1.x
            dy = n2.y - n1.y
            L_elem = sqrt(dx^2 + dy^2)
            x_elem = target.position_ratio * L_elem
            push!(traces, scatter(
                x = [sec_x],
                y = [sec_y],
                mode = "markers+text",
                marker = attr(symbol = "diamond", size = 14, color = "#d35400", line = attr(color = "#ffffff", width = 2)),
                text = ["Target Section"],
                textposition = "top center",
                textfont = attr(size = 11, color = "#d35400", family = "Segoe UI"),
                name = "Target Section (x = $(round(x_elem, digits=2)) m)",
                hovertemplate = "<b>Target Section</b><br>Elem: $(elem.id)<br>x from left: $(round(x_elem, digits=3)) m (of $(round(L_elem, digits=2)) m)<br>Global X: $(round(sec_x, digits=3)) m, Y: $(round(sec_y, digits=3)) m<extra></extra>"
            ))
        end
    end

    # 4. Supports Visualization
    pin_x, pin_y, pin_text = Float64[], Float64[], String[]
    roller_x, roller_y, roller_text = Float64[], Float64[], String[]
    fixed_x, fixed_y, fixed_text = Float64[], Float64[], String[]

    for sup in model.supports
        if !haskey(nodes_dict, sup.node_id)
            continue
        end
        n = nodes_dict[sup.node_id]
        if sup.rx && sup.ry && sup.rz
            push!(fixed_x, n.x)
            push!(fixed_y, n.y)
            push!(fixed_text, "Fixed Support (Node $(n.id))")
        elseif sup.rx && sup.ry && !sup.rz
            push!(pin_x, n.x)
            push!(pin_y, n.y)
            push!(pin_text, "Pin Support (Node $(n.id))")
        elseif !sup.rx && sup.ry
            push!(roller_x, n.x)
            push!(roller_y, n.y)
            push!(roller_text, "Roller Support (Node $(n.id))")
        end
    end

    if !isempty(pin_x)
        push!(traces, scatter(
            x = pin_x, y = pin_y,
            mode = "markers",
            marker = attr(symbol = "triangle-up", size = 17, color = "#27ae60", line = attr(color = "#1e8449", width = 2)),
            name = "Pin Support",
            text = pin_text,
            hovertemplate = "<b>%{text}</b><br>X: %{x} m, Y: %{y} m<extra></extra>"
        ))
    end
    if !isempty(roller_x)
        push!(traces, scatter(
            x = roller_x, y = roller_y,
            mode = "markers",
            marker = attr(symbol = "circle", size = 13, color = "#16a085", line = attr(color = "#0e6251", width = 2)),
            name = "Roller Support",
            text = roller_text,
            hovertemplate = "<b>%{text}</b><br>X: %{x} m, Y: %{y} m<extra></extra>"
        ))
    end
    if !isempty(fixed_x)
        push!(traces, scatter(
            x = fixed_x, y = fixed_y,
            mode = "markers",
            marker = attr(symbol = "square", size = 15, color = "#8e44ad", line = attr(color = "#5b2c6f", width = 2)),
            name = "Fixed Support",
            text = fixed_text,
            hovertemplate = "<b>%{text}</b><br>X: %{x} m, Y: %{y} m<extra></extra>"
        ))
    end

    # 5. Nodes
    node_x = [n.x for n in model.nodes]
    node_y = [n.y for n in model.nodes]
    node_text = ["Node $(n.id)" for n in model.nodes]
    push!(traces, scatter(
        x = node_x,
        y = node_y,
        mode = "markers+text",
        marker = attr(symbol = "circle", size = 10, color = "#2c3e50", line = attr(color = "#ffffff", width = 1.5)),
        text = [string(n.id) for n in model.nodes],
        textposition = "bottom center",
        textfont = attr(size = 11, color = "#2c3e50", family = "Segoe UI, sans-serif"),
        name = "Nodes",
        hovertext = node_text,
        hovertemplate = "<b>%{hovertext}</b><br>X: %{x:.2f} m, Y: %{y:.2f} m<extra></extra>"
    ))

    # 6. Highlight Target Node (if target is reaction)
    if target.target_type in (:Ry, :Rx, :Mz)
        if haskey(nodes_dict, target.target_id)
            tn = nodes_dict[target.target_id]
            push!(traces, scatter(
                x = [tn.x],
                y = [tn.y],
                mode = "markers",
                marker = attr(symbol = "star", size = 18, color = "#e74c3c", line = attr(color = "#922b21", width = 2)),
                name = "Target: Reaction at Node $(tn.id)",
                hovertemplate = "<b>Target Reaction</b><br>Node $(tn.id): $(target.name)<extra></extra>"
            ))
        end
    end

    layout = Layout(
        title = attr(
            text = "<b>Structural Geometry & Load Path</b> <span style='font-size:12px; color:#7f8c8d;'>(Target: $(target.name))</span>",
            x = 0.02,
            y = 0.98,
            xanchor = "left",
            yanchor = "top",
            font = attr(family = "Segoe UI, -apple-system, sans-serif", size = 14, color = "#2c3e50")
        ),
        xaxis = attr(
            title = "Global X (m)",
            zeroline = true,
            zerolinecolor = "#bdc3c7",
            gridcolor = "#ecf0f1",
            range = [min_x - pad_x, max_x + pad_x]
        ),
        yaxis = attr(
            title = "Global Y (m)",
            zeroline = true,
            zerolinecolor = "#bdc3c7",
            gridcolor = "#ecf0f1",
            scaleanchor = "x",
            scaleratio = 1.0,
            range = [min_y - pad_y, max_y + pad_y]
        ),
        plot_bgcolor = "#fafbfc",
        paper_bgcolor = "#ffffff",
        margin = attr(l = 50, r = 30, t = 45, b = 65),
        showlegend = true,
        legend = attr(
            orientation = "h",
            x = 0.5,
            xanchor = "center",
            y = -0.22,
            yanchor = "top",
            font = attr(size = 10, family = "Segoe UI")
        ),
        hovermode = "closest"
    )

    return Plot(traces, layout)
end

"""
Generates the Influence Line Diagram (ILD) plot with filled positive (blue)
and negative (red) areas, zero baseline, precise tooltips, and peak callouts.
"""
function plot_ild_diagram(result::ILDResult)
    points = result.points
    if isempty(points)
        return create_empty_figure("No ILD data computed.")
    end

    x_vals = [p.path_coord for p in points]
    y_vals = [p.ordinate for p in points]

    # Prepare filled areas for positive and negative
    # Splitting into positive and negative envelopes
    # To get clean filled zero-crossing shapes:
    y_pos = [max(y, 0.0) for y in y_vals]
    y_neg = [min(y, 0.0) for y in y_vals]

    traces = AbstractTrace[]

    # Positive area (blue)
    push!(traces, scatter(
        x = x_vals,
        y = y_pos,
        mode = "lines",
        line = attr(color = "rgba(41, 128, 185, 0.8)", width = 1),
        fill = "tozeroy",
        fillcolor = "rgba(41, 128, 185, 0.30)",
        name = "Positive ILD (+)",
        hoverinfo = "none"
    ))

    # Negative area (red)
    push!(traces, scatter(
        x = x_vals,
        y = y_neg,
        mode = "lines",
        line = attr(color = "rgba(231, 76, 60, 0.8)", width = 1),
        fill = "tozeroy",
        fillcolor = "rgba(231, 76, 60, 0.30)",
        name = "Negative ILD (-)",
        hoverinfo = "none"
    ))

    # Primary ILD Curve with crisp line and custom hover
    push!(traces, scatter(
        x = x_vals,
        y = y_vals,
        mode = "lines+markers",
        line = attr(color = "#1f3a52", width = 2.5),
        marker = attr(size = 4, color = "#1f3a52"),
        name = "ILD Ordinate",
        hovertemplate = "<b>Load Position:</b> %{x:.2f} m<br><b>Ordinate:</b> %{y:+.4f}<extra></extra>"
    ))

    # Annotations for Peak Positive and Peak Negative
    annotations = []

    if result.max_positive > 1e-4
        push!(annotations, attr(
            x = result.max_pos_x,
            y = result.max_positive,
            xref = "x", yref = "y",
            text = "<b>Max (+): +" * string(round(result.max_positive, digits=4)) * "</b>",
            showarrow = true,
            arrowhead = 2,
            arrowsize = 1,
            arrowwidth = 1.5,
            arrowcolor = "#2980b9",
            ax = 0,
            ay = -35,
            font = attr(color = "#1a5276", size = 11, family = "Segoe UI"),
            bgcolor = "rgba(235, 245, 251, 0.9)",
            bordercolor = "#2980b9",
            borderwidth = 1,
            borderpad = 3
        ))
    end

    if result.max_negative < -1e-4
        push!(annotations, attr(
            x = result.max_neg_x,
            y = result.max_negative,
            xref = "x", yref = "y",
            text = "<b>Max (-): " * string(round(result.max_negative, digits=4)) * "</b>",
            showarrow = true,
            arrowhead = 2,
            arrowsize = 1,
            arrowwidth = 1.5,
            arrowcolor = "#c0392b",
            ax = 0,
            ay = 35,
            font = attr(color = "#78281f", size = 11, family = "Segoe UI"),
            bgcolor = "rgba(253, 237, 236, 0.9)",
            bordercolor = "#c0392b",
            borderwidth = 1,
            borderpad = 3
        ))
    end

    layout = Layout(
        title = attr(
            text = "<b>Influence Line Diagram: $(result.target.name)</b> <span style='font-size:12px; color:#7f8c8d;'>[Units: $(result.unit_label)]</span>",
            x = 0.02,
            y = 0.98,
            xanchor = "left",
            yanchor = "top",
            font = attr(family = "Segoe UI, -apple-system, sans-serif", size = 14, color = "#2c3e50")
        ),
        xaxis = attr(
            title = "Moving Load Position along Path (m)",
            zeroline = true,
            zerolinecolor = "#2c3e50",
            zerolinewidth = 1.5,
            gridcolor = "#ecf0f1"
        ),
        yaxis = attr(
            title = "Influence Ordinate [η]",
            zeroline = true,
            zerolinecolor = "#2c3e50",
            zerolinewidth = 1.5,
            gridcolor = "#ecf0f1"
        ),
        annotations = annotations,
        plot_bgcolor = "#fafbfc",
        paper_bgcolor = "#ffffff",
        margin = attr(l = 60, r = 30, t = 45, b = 65),
        showlegend = true,
        legend = attr(
            orientation = "h",
            x = 0.5,
            xanchor = "center",
            y = -0.22,
            yanchor = "top",
            font = attr(size = 10, family = "Segoe UI")
        ),
        hovermode = "x unified"
    )

    return Plot(traces, layout)
end

end # module
