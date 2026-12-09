# ==============================================================================
# AeroBeam / FrameILD Studio: Professional Structural Influence Line Engine
# Built with Julia, Dash.jl, DashBootstrapComponents, PlotlyBase & LinearAlgebra
# ==============================================================================

using Dash
using DashBootstrapComponents
using PlotlyBase
using LinearAlgebra
using Printf

include("backend.jl")
using .StructuralBackend
include("plotting.jl")
using .StructuralPlotting

# Initialize Dash application with Bootswatch Flatly theme & FontAwesome icons
app = dash(
    external_stylesheets = [
        dbc_themes.FLATLY,
        "https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css"
    ],
    suppress_callback_exceptions = true
)

app.title = "AeroBeam | Enterprise ILD Studio"

# ------------------------------------------------------------------------------
# UI STYLING CONSTANTS & HELPERS
# ------------------------------------------------------------------------------
NAVBAR_STYLE = Dict(
    "backgroundColor" => "#1a252f",
    "color" => "#ecf0f1",
    "padding" => "12px 24px",
    "boxShadow" => "0 2px 10px rgba(0,0,0,0.15)",
    "marginBottom" => "16px"
)

CARD_HEADER_STYLE = Dict(
    "backgroundColor" => "#2c3e50",
    "color" => "#ffffff",
    "fontWeight" => "600",
    "fontSize" => "0.95rem",
    "padding" => "10px 16px",
    "borderTopLeftRadius" => "6px",
    "borderTopRightRadius" => "6px"
)

CARD_CONTAINER_STYLE = Dict(
    "borderRadius" => "8px",
    "boxShadow" => "0 4px 12px rgba(0,0,0,0.06)",
    "border" => "1px solid #e2e8f0",
    "marginBottom" => "16px",
    "backgroundColor" => "#ffffff"
)

CODE_INPUT_STYLE = Dict(
    "fontFamily" => "Consolas, 'Courier New', monospace",
    "fontSize" => "0.85rem",
    "backgroundColor" => "#f8fafc",
    "border" => "1px solid #cbd5e1"
)

# ------------------------------------------------------------------------------
# PRESET DEFINITIONS
# ------------------------------------------------------------------------------
BEAM_PRESETS = Dict(
    "2span" => (
        spans = "6.0, 6.0",
        pins = "1",
        rollers = "2, 3",
        fixed = "",
        ttype = "moment",
        telem = 1,
        tx = 3.0,
        tnode = 1
    ),
    "3span" => (
        spans = "8.0, 12.0, 8.0",
        pins = "1",
        rollers = "2, 3, 4",
        fixed = "",
        ttype = "moment",
        telem = 2,
        tx = 6.0,
        tnode = 2
    ),
    "propped" => (
        spans = "8.0",
        pins = "",
        rollers = "2",
        fixed = "1",
        ttype = "shear",
        telem = 1,
        tx = 4.0,
        tnode = 1
    ),
    "overhang" => (
        spans = "3.0, 10.0, 3.0",
        pins = "2",
        rollers = "3",
        fixed = "",
        ttype = "moment",
        telem = 2,
        tx = 5.0,
        tnode = 2
    )
)

FRAME_PRESETS = Dict(
    "portal" => (
        nodes = "1, 0.0, 0.0\n2, 0.0, 4.0\n3, 6.0, 4.0\n4, 6.0, 0.0",
        elements = "1, 1, 2, 0.04, 0.0008, 2.0e11\n2, 2, 3, 0.04, 0.0008, 2.0e11\n3, 4, 3, 0.04, 0.0008, 2.0e11",
        supports = "1, 1, 1, 1\n4, 1, 1, 1",
        loadpath = "2, 3",
        ttype = "moment",
        tid = 2,
        tx = 3.0
    ),
    "twobay" => (
        nodes = "1, 0.0, 0.0\n2, 0.0, 5.0\n3, 8.0, 0.0\n4, 8.0, 5.0\n5, 16.0, 0.0\n6, 16.0, 5.0",
        elements = "1, 1, 2, 0.05, 0.001, 2.0e11\n2, 3, 4, 0.05, 0.001, 2.0e11\n3, 5, 6, 0.05, 0.001, 2.0e11\n4, 2, 4, 0.08, 0.003, 2.0e11\n5, 4, 6, 0.08, 0.003, 2.0e11",
        supports = "1, 1, 1, 1\n3, 1, 1, 1\n5, 1, 1, 1",
        loadpath = "2, 4, 6",
        ttype = "moment",
        tid = 4,
        tx = 4.0
    ),
    "gable" => (
        nodes = "1, 0.0, 0.0\n2, 0.0, 4.0\n3, 5.0, 6.0\n4, 10.0, 4.0\n5, 10.0, 0.0",
        elements = "1, 1, 2, 0.04, 0.0008, 2.0e11\n2, 2, 3, 0.04, 0.0008, 2.0e11\n3, 3, 4, 0.04, 0.0008, 2.0e11\n4, 5, 4, 0.04, 0.0008, 2.0e11",
        supports = "1, 1, 1, 1\n5, 1, 1, 1",
        loadpath = "2, 3, 4",
        ttype = "moment",
        tid = 2,
        tx = 2.69
    )
)

# ------------------------------------------------------------------------------
# SIDEBAR COMPONENTS - CONTINUOUS BEAM MODE
# ------------------------------------------------------------------------------
function build_beam_sidebar()
    return html_div(
        id = "beam-inputs-container",
        children = [
            # Preset selector
            html_div([
                html_label([html_i(className="fa-solid fa-bookmark me-2 text-primary"), "Load Structural Preset:"], className="fw-bold text-secondary mb-1", style=Dict("fontSize" => "0.85rem")),
                dbc_select(
                    id = "beam-preset-select",
                    options = [
                        Dict("label" => "Custom Definition", "value" => "custom"),
                        Dict("label" => "3-Span Highway Bridge (8m + 12m + 8m)", "value" => "3span"),
                        Dict("label" => "2-Span Symmetrical Beam (6m + 6m)", "value" => "2span"),
                        Dict("label" => "Propped Cantilever (8m)", "value" => "propped"),
                        Dict("label" => "Overhanging Beam (3m + 10m + 3m)", "value" => "overhang")
                    ],
                    value = "3span",
                    size = "sm",
                    className = "mb-3"
                )
            ]),

            # Span Lengths
            html_div([
                html_label([html_i(className="fa-solid fa-ruler-horizontal me-2 text-info"), "Span Lengths (m, comma-separated):"], className="fw-bold mb-1", style=Dict("fontSize" => "0.85rem")),
                dbc_input(
                    id = "beam-spans",
                    type = "text",
                    value = "8.0, 12.0, 8.0",
                    placeholder = "e.g. 6.0, 8.0, 6.0",
                    size = "sm",
                    className = "mb-2"
                ),
                html_small("Nodes are numbered automatically from 1 to N+1 along the spans.", className="text-muted d-block mb-3", style=Dict("fontSize" => "0.75rem"))
            ]),

            # Boundary Conditions
            html_div([
                html_label([html_i(className="fa-solid fa-anchor me-2 text-success"), "Support Restraints (Node IDs):"], className="fw-bold mb-1", style=Dict("fontSize" => "0.85rem")),
                dbc_row([
                    dbc_col([
                        html_label("Pin (Rx, Ry):", className="text-muted", style=Dict("fontSize" => "0.75rem")),
                        dbc_input(id="beam-pins", type="text", value="1", placeholder="e.g. 1", size="sm", className="mb-2")
                    ], width=4),
                    dbc_col([
                        html_label("Roller (Ry):", className="text-muted", style=Dict("fontSize" => "0.75rem")),
                        dbc_input(id="beam-rollers", type="text", value="2, 3, 4", placeholder="e.g. 2, 3", size="sm", className="mb-2")
                    ], width=4),
                    dbc_col([
                        html_label("Fixed (Rx, Ry, Mz):", className="text-muted", style=Dict("fontSize" => "0.75rem")),
                        dbc_input(id="beam-fixed", type="text", value="", placeholder="e.g. 1", size="sm", className="mb-2")
                    ], width=4)
                ])
            ]),

            # Section & Material Properties Accordion/Card
            html_details([
                html_summary([html_i(className="fa-solid fa-layer-group me-2 text-secondary"), "Section & Material Properties (E, A, I)"], className="fw-bold text-secondary mb-2", style=Dict("fontSize" => "0.8rem", "cursor" => "pointer")),
                dbc_card([
                    dbc_cardbody([
                        dbc_row([
                            dbc_col([
                                html_label("E (GPa):", style=Dict("fontSize" => "0.75rem")),
                                dbc_input(id="beam-e", type="number", value=200.0, step=1.0, size="sm")
                            ], width=4),
                            dbc_col([
                                html_label("A (m²):", style=Dict("fontSize" => "0.75rem")),
                                dbc_input(id="beam-a", type="number", value=0.01, step=0.001, size="sm")
                            ], width=4),
                            dbc_col([
                                html_label("I (m⁴):", style=Dict("fontSize" => "0.75rem")),
                                dbc_input(id="beam-i", type="number", value=0.0001, step=0.00001, size="sm")
                            ], width=4)
                        ])
                    ], className="p-2")
                ], className="mb-3 border-light bg-light")
            ], className="mb-3"),

            # ILD Target Configuration
            html_div([
                html_label([html_i(className="fa-solid fa-crosshairs me-2 text-danger"), "Influence Line Target Action:"], className="fw-bold mb-1", style=Dict("fontSize" => "0.85rem")),
                dbc_select(
                    id = "beam-target-type",
                    options = [
                        Dict("label" => "Bending Moment [M] at Section", "value" => "moment"),
                        Dict("label" => "Shear Force [V] at Section", "value" => "shear"),
                        Dict("label" => "Vertical Reaction [Ry] at Support", "value" => "Ry")
                    ],
                    value = "moment",
                    size = "sm",
                    className = "mb-2"
                ),

                # Section selector container (visible when shear or moment)
                html_div(
                    id = "beam-section-target-box",
                    children = [
                        dbc_row([
                            dbc_col([
                                html_label("Target Span #:", style=Dict("fontSize" => "0.75rem", "fontWeight" => "600")),
                                dbc_input(id="beam-target-elem", type="number", value=2, min=1, step=1, size="sm")
                            ], width=5),
                            dbc_col([
                                html_label("Distance x from Left (m):", style=Dict("fontSize" => "0.75rem", "fontWeight" => "600")),
                                dbc_input(
                                    id = "beam-target-x",
                                    type = "number",
                                    value = 6.0,
                                    min = 0.0,
                                    step = 0.1,
                                    size = "sm"
                                )
                            ], width=7)
                        ], className="mb-2")
                    ]
                ),

                # Reaction node selector (visible when reaction)
                html_div(
                    id = "beam-node-target-box",
                    style = Dict("display" => "none"),
                    children = [
                        html_label("Target Support Node ID:", style=Dict("fontSize" => "0.75rem")),
                        dbc_input(id="beam-target-node", type="number", value=2, min=1, step=1, size="sm", className="mb-2")
                    ]
                )
            ])
        ]
    )
end

# ------------------------------------------------------------------------------
# SIDEBAR COMPONENTS - 2D RIGID FRAME MODE
# ------------------------------------------------------------------------------
function build_frame_sidebar()
    return html_div(
        id = "frame-inputs-container",
        style = Dict("display" => "none"),
        children = [
            # Preset selector
            html_div([
                html_label([html_i(className="fa-solid fa-bookmark me-2 text-primary"), "Load Structural Preset:"], className="fw-bold text-secondary mb-1", style=Dict("fontSize" => "0.85rem")),
                dbc_select(
                    id = "frame-preset-select",
                    options = [
                        Dict("label" => "Custom Definition", "value" => "custom"),
                        Dict("label" => "Single-Bay Industrial Portal Frame (H=4m, L=6m)", "value" => "portal"),
                        Dict("label" => "2-Bay Bridge Pier & Deck Bent (L=16m, H=5m)", "value" => "twobay"),
                        Dict("label" => "Gable / Pitched Roof Rigid Frame", "value" => "gable")
                    ],
                    value = "portal",
                    size = "sm",
                    className = "mb-3"
                )
            ]),

            # Node Coordinates Textarea
            html_div([
                html_label([html_i(className="fa-solid fa-location-dot me-2 text-primary"), "Node Coordinates (ID, X, Y):"], className="fw-bold mb-1", style=Dict("fontSize" => "0.85rem")),
                dbc_textarea(
                    id = "frame-nodes",
                    value = FRAME_PRESETS["portal"].nodes,
                    rows = 4,
                    style = CODE_INPUT_STYLE,
                    className = "mb-2"
                )
            ]),

            # Element Connectivity Textarea
            html_div([
                html_label([html_i(className="fa-solid fa-draw-polygon me-2 text-info"), "Elements (ID, Start, End, [A, I, E]):"], className="fw-bold mb-1", style=Dict("fontSize" => "0.85rem")),
                dbc_textarea(
                    id = "frame-elements",
                    value = FRAME_PRESETS["portal"].elements,
                    rows = 4,
                    style = CODE_INPUT_STYLE,
                    className = "mb-2"
                )
            ]),

            # Support Restraints Textarea
            html_div([
                html_label([html_i(className="fa-solid fa-anchor me-2 text-success"), "Supports (NodeID, Rx, Ry, Rz):"], className="fw-bold mb-1", style=Dict("fontSize" => "0.85rem")),
                dbc_textarea(
                    id = "frame-supports",
                    value = FRAME_PRESETS["portal"].supports,
                    rows = 3,
                    style = CODE_INPUT_STYLE,
                    className = "mb-2"
                )
            ]),

            # Moving Deck Load Path
            html_div([
                html_label([html_i(className="fa-solid fa-truck-moving me-2 text-warning"), "Load Path (Deck Node Sequence or Element ID):"], className="fw-bold mb-1", style=Dict("fontSize" => "0.85rem")),
                dbc_input(
                    id = "frame-loadpath",
                    type = "text",
                    value = "2, 3",
                    placeholder = "e.g. 2, 3 or 2, 4, 6",
                    size = "sm",
                    className = "mb-2"
                ),
                html_small("Defines the deck line where unit vertical load P = 1 travels.", className="text-muted d-block mb-3", style=Dict("fontSize" => "0.75rem"))
            ]),

            # Target Configuration
            html_div([
                html_label([html_i(className="fa-solid fa-crosshairs me-2 text-danger"), "Influence Line Target Action:"], className="fw-bold mb-1", style=Dict("fontSize" => "0.85rem")),
                dbc_select(
                    id = "frame-target-type",
                    options = [
                        Dict("label" => "Bending Moment [M] at Element Section", "value" => "moment"),
                        Dict("label" => "Shear Force [V] at Element Section", "value" => "shear"),
                        Dict("label" => "Axial Force [N] in Element", "value" => "axial"),
                        Dict("label" => "Vertical Reaction [Ry] at Node", "value" => "Ry"),
                        Dict("label" => "Horizontal Reaction [Rx] at Node", "value" => "Rx"),
                        Dict("label" => "Moment Reaction [Mz] at Node", "value" => "Mz")
                    ],
                    value = "moment",
                    size = "sm",
                    className = "mb-2"
                ),

                dbc_row([
                    dbc_col([
                        html_label("Target Node / Elem ID:", style=Dict("fontSize" => "0.75rem", "fontWeight" => "600")),
                        dbc_input(id="frame-target-id", type="number", value=2, min=1, step=1, size="sm")
                    ], width=5),
                    dbc_col([
                        html_label("Distance x from Left (m):", style=Dict("fontSize" => "0.75rem", "fontWeight" => "600")),
                        dbc_input(
                            id = "frame-target-x",
                            type = "number",
                            value = 3.0,
                            min = 0.0,
                            step = 0.1,
                            size = "sm"
                        )
                    ], width=7)
                ], className="mb-2")
            ])
        ]
    )
end

# ------------------------------------------------------------------------------
# KPI / METRIC CARDS GENERATOR
# ------------------------------------------------------------------------------
function create_kpi_cards(result::Union{ILDResult, Nothing}, target_desc::String, status_text::String)
    if result === nothing
        return dbc_row([
            dbc_col(dbc_card(dbc_cardbody([html_p("Status", className="text-muted small mb-0"), html_h6(status_text, className="text-secondary fw-bold mb-0")]), className="border-0 shadow-sm"), width=12)
        ])
    end

    return dbc_row([
        # Target Description
        dbc_col([
            dbc_card([
                dbc_cardbody([
                    html_div([
                        html_span([html_i(className="fa-solid fa-bullseye me-1 text-primary"), "Target Action"], className="text-muted small d-block"),
                        html_span(result.target.name, className="fw-bold text-dark text-truncate d-block", style=Dict("fontSize" => "0.95rem")),
                        html_span(result.unit_label, className="badge bg-light text-secondary border mt-1", style=Dict("fontSize" => "0.7rem"))
                    ])
                ], className="p-2")
            ], className="border-0 shadow-sm bg-white h-100")
        ], width=12, md=3),

        # Peak Positive Ordinate
        dbc_col([
            dbc_card([
                dbc_cardbody([
                    html_div([
                        html_span([html_i(className="fa-solid fa-arrow-trend-up me-1 text-info"), "Peak Positive η⁺"], className="text-muted small d-block"),
                        html_span(string("+", round(result.max_positive, digits=4)), className="fw-bold text-primary", style=Dict("fontSize" => "1.25rem")),
                        html_span(" @ x = $(round(result.max_pos_x, digits=2)) m", className="text-muted small ms-1")
                    ])
                ], className="p-2")
            ], className="border-0 shadow-sm bg-white h-100")
        ], width=6, md=3),

        # Peak Negative Ordinate
        dbc_col([
            dbc_card([
                dbc_cardbody([
                    html_div([
                        html_span([html_i(className="fa-solid fa-arrow-trend-down me-1 text-danger"), "Peak Negative η⁻"], className="text-muted small d-block"),
                        html_span(string(round(result.max_negative, digits=4)), className="fw-bold text-danger", style=Dict("fontSize" => "1.25rem")),
                        html_span(" @ x = $(round(result.max_neg_x, digits=2)) m", className="text-muted small ms-1")
                    ])
                ], className="p-2")
            ], className="border-0 shadow-sm bg-white h-100")
        ], width=6, md=3),

        # Net Live Load Influence Areas
        dbc_col([
            dbc_card([
                dbc_cardbody([
                    html_div([
                        html_span([html_i(className="fa-solid fa-chart-area me-1 text-success"), "Influence Areas (UDL Envelopes)"], className="text-muted small d-block"),
                        html_div([
                            html_span([html_strong("A⁺: "), "+", string(round(result.pos_area, digits=3))], className="badge bg-info bg-opacity-25 text-primary border border-info me-1"),
                            html_span([html_strong("A⁻: "), string(round(result.neg_area, digits=3))], className="badge bg-danger bg-opacity-25 text-danger border border-danger")
                        ], className="mt-1")
                    ])
                ], className="p-2")
            ], className="border-0 shadow-sm bg-white h-100")
        ], width=12, md=3)
    ], className="g-2 mb-3")
end

# ------------------------------------------------------------------------------
# APPLICATION MAIN LAYOUT
# ------------------------------------------------------------------------------
app.layout = html_div([
    # Top Navigation Bar
    html_header([
        dbc_container([
            dbc_row([
                dbc_col([
                    html_div([
                        html_i(className="fa-solid fa-bridge-water fa-2x me-3 text-info"),
                        html_div([
                            html_h4("AeroBeam / FrameILD Studio", className="mb-0 text-white fw-bold"),
                            html_span("Direct Stiffness Method • Influence Line Diagram Generator • Continuous Beams & 2D Frames", className="text-light small opacity-75")
                        ])
                    ], className="d-flex align-items-center")
                ], width=8),
                dbc_col([
                    html_div([
                        html_span(id="header-badge", className="badge bg-primary text-white p-2 fs-6 shadow-sm", children="Mode: Continuous Beam ILD")
                    ], className="d-flex justify-content-end align-items-center h-100")
                ], width=4)
            ])
        ], fluid=true)
    ], style=NAVBAR_STYLE),

    # Main Body Container
    dbc_container([
        # Top-Level Tabs
        dbc_row([
            dbc_col([
                dcc_tabs(
                    id = "mode-tabs",
                    value = "tab-beam",
                    className = "custom-tabs mb-3 shadow-sm rounded",
                    children = [
                        dcc_tab(
                            label = "Continuous Beam ILD",
                            value = "tab-beam",
                            className = "custom-tab",
                            selected_className = "custom-tab--selected"
                        ),
                        dcc_tab(
                            label = "2D Rigid Frame ILD",
                            value = "tab-frame",
                            className = "custom-tab",
                            selected_className = "custom-tab--selected"
                        )
                    ]
                )
            ], width=12)
        ]),

        dbc_row([
            # ------------------------------------------------------------------
            # LEFT COLUMN: DYNAMIC INPUT SIDEBAR
            # ------------------------------------------------------------------
            dbc_col([
                dbc_card([
                    dbc_cardheader([
                        html_div([
                            html_span([html_i(className="fa-solid fa-sliders me-2"), "Model & Analysis Parameters"], className="fw-bold"),
                            html_span("DSM v2.5", className="badge bg-dark bg-opacity-50 text-light float-end")
                        ])
                    ], style=CARD_HEADER_STYLE),

                    dbc_cardbody([
                        # Dynamic Sidebar Content
                        build_beam_sidebar(),
                        build_frame_sidebar(),

                        html_hr(className="my-3"),

                        # Discretization Steps Slider
                        html_div([
                            html_label([html_i(className="fa-solid fa-gauge-high me-2 text-primary"), "Load Stepper Discretization (Points/Span):"], className="fw-bold mb-1", style=Dict("fontSize" => "0.85rem")),
                            dcc_slider(
                                id = "steps-slider",
                                min = 10,
                                max = 50,
                                step = 5,
                                value = 25,
                                marks = Dict(10=>"10", 25=>"25 (Fast)", 40=>"40", 50=>"50 (Fine)"),
                                className = "mb-3"
                            )
                        ]),

                        # Action Buttons
                        dbc_button([
                            html_i(className="fa-solid fa-calculator me-2"),
                            "Compute Influence Line"
                        ], id="btn-calc", color="primary", size="lg", className="w-100 fw-bold shadow-sm")
                    ])
                ], style=CARD_CONTAINER_STYLE)
            ], width=12, lg=4),

            # ------------------------------------------------------------------
            # RIGHT COLUMN: KPI METRICS & MAIN PLOT CANVASES
            # ------------------------------------------------------------------
            dbc_col([
                # Alert / Notification Box
                html_div(id="alert-container", className="mb-2"),

                # KPI / Metric Badges Container
                html_div(id="kpi-cards-container", children=create_kpi_cards(nothing, "", "Ready to calculate.")),

                # Top Graph: Structural Model Canvas
                dbc_card([
                    dbc_cardheader([
                        html_span([html_i(className="fa-solid fa-draw-polygon me-2 text-info"), "Structural Model & Discretized Geometry"], className="fw-bold text-dark"),
                        html_span("Target highlighted in orange / star", className="text-muted small float-end")
                    ], className="bg-light border-bottom"),
                    dbc_cardbody([
                        dcc_graph(
                            id = "graph-structure",
                            figure = create_empty_figure("Initializing Structural Geometry..."),
                            style = Dict("height" => "420px")
                        )
                    ], className="p-1")
                ], style=CARD_CONTAINER_STYLE),

                # Bottom Graph: Influence Line Diagram Canvas
                dbc_card([
                    dbc_cardheader([
                        html_span([html_i(className="fa-solid fa-chart-line me-2 text-primary"), "Influence Line Diagram (Filled Area Envelope)"], className="fw-bold text-dark"),
                        html_span([
                            html_span("■ Positive Live Load Region (+)", className="text-primary me-3 small fw-bold"),
                            html_span("■ Negative Live Load Region (-)", className="text-danger small fw-bold")
                        ], className="float-end")
                    ], className="bg-light border-bottom"),
                    dbc_cardbody([
                        dcc_graph(
                            id = "graph-ild",
                            figure = create_empty_figure("Initializing Influence Line Diagram..."),
                            style = Dict("height" => "420px")
                        )
                    ], className="p-1")
                ], style=CARD_CONTAINER_STYLE)
            ], width=12, lg=8)
        ]),

        # Technical Footer
        html_footer([
            html_hr(className="mt-4 mb-2"),
            html_p([
                html_strong("Theory & Engine: "),
                "Rigorous Direct Stiffness Method (DSM) with 2D Euler-Bernoulli beam elements. In-span load stepping uses exact cubic Hermite fixed-end actions and equivalent nodal force transformations for arbitrary load locations.",
                html_br(),
                "Influence lines plotted per Müller-Breslau kinematic principle and Maxwell-Betti reciprocal theorem."
            ], className="text-center text-muted small pb-4 mb-0")
        ])
    ], fluid=true)
])

# ------------------------------------------------------------------------------
# CALLBACK 1: DYNAMIC SIDEBAR VISIBILITY & HEADER BADGE
# ------------------------------------------------------------------------------
callback!(
    app,
    Output("beam-inputs-container", "style"),
    Output("frame-inputs-container", "style"),
    Output("header-badge", "children"),
    Input("mode-tabs", "value")
) do active_tab
    if active_tab == "tab-beam"
        return (
            Dict("display" => "block"),
            Dict("display" => "none"),
            "Mode: Continuous Beam ILD"
        )
    else
        return (
            Dict("display" => "none"),
            Dict("display" => "block"),
            "Mode: 2D Rigid Frame ILD"
        )
    end
end

# ------------------------------------------------------------------------------
# CALLBACK 2: BEAM TARGET SELECTOR TOGGLE (Section vs Node)
# ------------------------------------------------------------------------------
callback!(
    app,
    Output("beam-section-target-box", "style"),
    Output("beam-node-target-box", "style"),
    Input("beam-target-type", "value")
) do ttype
    if ttype == "Ry"
        return (Dict("display" => "none"), Dict("display" => "block"))
    else
        return (Dict("display" => "block"), Dict("display" => "none"))
    end
end

# ------------------------------------------------------------------------------
# CALLBACK 3: BEAM PRESET LOADER
# ------------------------------------------------------------------------------
callback!(
    app,
    Output("beam-spans", "value"),
    Output("beam-pins", "value"),
    Output("beam-rollers", "value"),
    Output("beam-fixed", "value"),
    Output("beam-target-type", "value"),
    Output("beam-target-elem", "value"),
    Output("beam-target-x", "value"),
    Output("beam-target-node", "value"),
    Input("beam-preset-select", "value")
) do preset_key
    if haskey(BEAM_PRESETS, preset_key)
        p = BEAM_PRESETS[preset_key]
        return (p.spans, p.pins, p.rollers, p.fixed, p.ttype, p.telem, p.tx, p.tnode)
    else
        # Return current values or defaults if custom
        return ("8.0, 12.0, 8.0", "1", "2, 3, 4", "", "moment", 2, 6.0, 2)
    end
end

# ------------------------------------------------------------------------------
# CALLBACK 4: FRAME PRESET LOADER
# ------------------------------------------------------------------------------
callback!(
    app,
    Output("frame-nodes", "value"),
    Output("frame-elements", "value"),
    Output("frame-supports", "value"),
    Output("frame-loadpath", "value"),
    Output("frame-target-type", "value"),
    Output("frame-target-id", "value"),
    Output("frame-target-x", "value"),
    Input("frame-preset-select", "value")
) do preset_key
    if haskey(FRAME_PRESETS, preset_key)
        p = FRAME_PRESETS[preset_key]
        return (p.nodes, p.elements, p.supports, p.loadpath, p.ttype, p.tid, p.tx)
    else
        p = FRAME_PRESETS["portal"]
        return (p.nodes, p.elements, p.supports, p.loadpath, p.ttype, p.tid, p.tx)
    end
end

# ------------------------------------------------------------------------------
# CALLBACK 5: PRIMARY STRUCTURAL SOLVER & ILD GRAPHING PIPELINE
# ------------------------------------------------------------------------------
callback!(
    app,
    Output("graph-structure", "figure"),
    Output("graph-ild", "figure"),
    Output("kpi-cards-container", "children"),
    Output("alert-container", "children"),
    Input("btn-calc", "n_clicks"),
    Input("mode-tabs", "value"),
    # Beam States
    State("beam-spans", "value"),
    State("beam-pins", "value"),
    State("beam-rollers", "value"),
    State("beam-fixed", "value"),
    State("beam-target-type", "value"),
    State("beam-target-node", "value"),
    State("beam-target-elem", "value"),
    State("beam-target-x", "value"),
    State("beam-e", "value"),
    State("beam-a", "value"),
    State("beam-i", "value"),
    # Frame States
    State("frame-nodes", "value"),
    State("frame-elements", "value"),
    State("frame-supports", "value"),
    State("frame-loadpath", "value"),
    State("frame-target-type", "value"),
    State("frame-target-id", "value"),
    State("frame-target-x", "value"),
    # General Analysis Settings
    State("steps-slider", "value")
) do n_clicks, active_tab,
     b_spans, b_pins, b_rollers, b_fixed, b_ttype, b_tnode, b_telem, b_tx, b_e, b_a, b_i,
     f_nodes, f_elements, f_supports, f_loadpath, f_ttype, f_tid, f_tx,
     n_steps

    steps_val = n_steps === nothing ? 25 : Int(n_steps)

    try
        if active_tab == "tab-beam"
            # ------------------------------------------------------------------
            # PROCESS CONTINUOUS BEAM MODE
            # ------------------------------------------------------------------
            spans_vec = parse_number_list(b_spans === nothing ? "8.0, 12.0, 8.0" : string(b_spans))
            pins_vec = parse_int_list(b_pins === nothing ? "1" : string(b_pins))
            rollers_vec = parse_int_list(b_rollers === nothing ? "2, 3, 4" : string(b_rollers))
            fixed_vec = parse_int_list(b_fixed === nothing ? "" : string(b_fixed))

            E_val = (b_e === nothing ? 200.0 : Float64(b_e)) * 1.0e9 # convert GPa to N/m²
            A_val = b_a === nothing ? 0.01 : Float64(b_a)
            I_val = b_i === nothing ? 0.0001 : Float64(b_i)

            # Build Beam Model
            model = create_beam_model(spans_vec, pins_vec, rollers_vec, fixed_vec; E=E_val, A=A_val, I=I_val)

            # Build Target
            ttype_sym = Symbol(b_ttype === nothing ? "moment" : b_ttype)
            target = if ttype_sym == :Ry
                node_id = b_tnode === nothing ? 1 : Int(b_tnode)
                ILDTarget(:Ry, node_id, 0.0, "Reaction Ry at Node $(node_id)")
            else
                elem_id = b_telem === nothing ? 1 : Int(b_telem)
                if elem_id > length(spans_vec)
                    elem_id = length(spans_vec)
                end
                if elem_id < 1
                    elem_id = 1
                end
                span_L = spans_vec[elem_id]
                x_val = if b_tx === nothing
                    0.5 * span_L
                elseif b_tx isa Number
                    Float64(b_tx)
                else
                    val = tryparse(Float64, string(b_tx))
                    val === nothing ? 0.5 * span_L : val
                end
                x_clamped = clamp(x_val, 0.0, span_L)
                ratio = span_L > 0.0 ? (x_clamped / span_L) : 0.0
                act_name = ttype_sym == :shear ? "Shear Force [V]" : "Bending Moment [M]"
                target_desc = "$(act_name) at Span $(elem_id) (x = $(round(x_clamped, digits=2)) m / $(round(span_L, digits=2)) m)"
                ILDTarget(ttype_sym, elem_id, ratio, target_desc)
            end

            # Continuous beam load path: all spans consecutively [1, 2, ..., N]
            load_path_ids = collect(1:length(spans_vec))

            # Solve ILD
            result = compute_ild(model, load_path_ids, target; steps_per_element=steps_val)

            fig_struct = plot_structural_model(model, target, load_path_ids)
            fig_ild = plot_ild_diagram(result)
            kpi_html = create_kpi_cards(result, target.name, "Analysis complete.")

            alert_html = dbc_alert([
                html_i(className="fa-solid fa-circle-check me-2"),
                "Continuous beam model solved successfully. Discretized across $(length(spans_vec)) spans."
            ], color="success", dismissable=true, duration=4000)

            return (fig_struct, fig_ild, kpi_html, alert_html)

        else
            # ------------------------------------------------------------------
            # PROCESS 2D RIGID FRAME MODE
            # ------------------------------------------------------------------
            raw_nodes = f_nodes === nothing ? FRAME_PRESETS["portal"].nodes : string(f_nodes)
            raw_elements = f_elements === nothing ? FRAME_PRESETS["portal"].elements : string(f_elements)
            raw_supports = f_supports === nothing ? FRAME_PRESETS["portal"].supports : string(f_supports)
            raw_loadpath = f_loadpath === nothing ? FRAME_PRESETS["portal"].loadpath : string(f_loadpath)

            nodes_vec = parse_frame_nodes(raw_nodes)
            elements_vec = parse_frame_elements(raw_elements)
            supports_vec = parse_frame_supports(raw_supports)

            model = FrameModel2D(nodes_vec, elements_vec, supports_vec)

            # Resolve load path (can be sequence of deck nodes or element IDs)
            path_segments = resolve_load_path(raw_loadpath, elements_vec)

            # Build Target
            ftype_sym = Symbol(f_ttype === nothing ? "moment" : f_ttype)
            target_id = f_tid === nothing ? 1 : Int(f_tid)

            target = if ftype_sym in (:moment, :shear, :axial)
                elem_idx = findfirst(e -> e.id == target_id, elements_vec)
                elem_L = 1.0
                if elem_idx !== nothing
                    elem = elements_vec[elem_idx]
                    nodes_dict = Dict(n.id => n for n in nodes_vec)
                    n1 = nodes_dict[elem.node_start]
                    n2 = nodes_dict[elem.node_end]
                    elem_L = sqrt((n2.x - n1.x)^2 + (n2.y - n1.y)^2)
                end
                x_val = if f_tx === nothing
                    0.5 * elem_L
                elseif f_tx isa Number
                    Float64(f_tx)
                else
                    val = tryparse(Float64, string(f_tx))
                    val === nothing ? 0.5 * elem_L : val
                end
                x_clamped = clamp(x_val, 0.0, elem_L)
                ratio = elem_L > 0.0 ? (x_clamped / elem_L) : 0.0
                act_name = if ftype_sym == :moment
                    "Bending Moment [M]"
                elseif ftype_sym == :shear
                    "Shear Force [V]"
                else
                    "Axial Force [N]"
                end
                target_name = "$(act_name) in Elem $(target_id) (x = $(round(x_clamped, digits=2)) m / $(round(elem_L, digits=2)) m)"
                ILDTarget(ftype_sym, target_id, ratio, target_name)
            else
                target_name = if ftype_sym == :Ry
                    "Vertical Reaction [Ry] at Node $(target_id)"
                elseif ftype_sym == :Rx
                    "Horizontal Reaction [Rx] at Node $(target_id)"
                elseif ftype_sym == :Mz
                    "Moment Reaction [Mz] at Node $(target_id)"
                else
                    "Target $(target_id)"
                end
                ILDTarget(ftype_sym, target_id, 0.0, target_name)
            end

            # Solve ILD
            result = compute_ild(model, path_segments, target; steps_per_element=steps_val)

            fig_struct = plot_structural_model(model, target, path_segments)
            fig_ild = plot_ild_diagram(result)
            kpi_html = create_kpi_cards(result, target.name, "Analysis complete.")

            alert_html = dbc_alert([
                html_i(className="fa-solid fa-circle-check me-2"),
                "2D Frame model solved successfully with $(length(elements_vec)) members and $(length(nodes_vec)) nodes."
            ], color="success", dismissable=true, duration=4000)

            return (fig_struct, fig_ild, kpi_html, alert_html)
        end

    catch err
        # Catch singular matrices, input parsing issues, unstable geometry
        err_msg = sprint(showerror, err)
        
        # Build empty/fallback figures
        fig_struct = create_empty_figure("Model geometry paused due to error.")
        fig_ild = create_empty_figure("ILD computation paused. Please review inputs.")
        kpi_html = create_kpi_cards(nothing, "Error", "Computation halted.")

        alert_html = dbc_alert([
            html_i(className="fa-solid fa-triangle-exclamation me-2"),
            html_strong("Structural Computation Notice: "),
            err_msg
        ], color="danger", dismissable=false)

        return (fig_struct, fig_ild, kpi_html, alert_html)
    end
end

# ------------------------------------------------------------------------------
# SERVER ENTRY POINT
# ------------------------------------------------------------------------------
if abspath(PROGRAM_FILE) == @__FILE__
    port = parse(Int, get(ENV, "PORT", "8050"))
    println("==================================================================")
    println(" AeroBeam / FrameILD Studio Server Launching")
    println(" Direct Stiffness Method Engine Loaded Successfully")
    println(" Running locally at: http://127.0.0.1:$(port)")
    println("==================================================================")
    run_server(app, "0.0.0.0", port, debug=false)
end
