---
title: AeroBeam ILD Studio
emoji: 🌉
colorFrom: blue
colorTo: indigo
sdk: docker
app_port: 7860
pinned: false
---

# AeroBeam / FrameILD Studio
### Enterprise Influence Line Diagram (ILD) Engine for Continuous Beams & 2D Rigid Frames

Built with **Julia 1.12**, **Dash.jl**, **DashBootstrapComponents**, **PlotlyBase**, and **LinearAlgebra**.

---

## 1. Executive Summary & Capabilities

**AeroBeam / FrameILD Studio** is an enterprise-grade structural engineering web application designed to compute and visualize exact Influence Line Diagrams (ILDs) for multi-span continuous beams and complex 2D rigid frames.

Unlike approximate or simplified textbook methods, this application implements a full **Direct Stiffness Method (DSM)** finite element solver coupled with an exact in-span moving load stepper that resolves Hermite cubic fixed-end actions into equivalent global nodal forces.

### Key Engineering Features:
- **Dual Structural Solvers:** Seamlessly switch between **Continuous Beam** mode and **2D Rigid Frame** mode using dynamic top-level navigation tabs.
- **Arbitrary Load Paths:** In frame mode, define any continuous or branched deck line (sequence of node IDs or element IDs) across horizontal, vertical, or inclined members.
- **Comprehensive Target Actions:**
  - Support Reactions: Vertical Reaction ($R_y$), Horizontal Reaction ($R_x$), and Fixed-End Moment Reaction ($M_z$).
  - Internal Section Actions: Bending Moment ($M$), Shear Force ($V$), and Axial Force ($N$) at any relative section coordinate $x/L \in [0, 1]$.
- **Müller-Breslau Live Load Envelopes:**
  - Computes peak positive influence ordinate $\eta_{max}^+$ and load location.
  - Computes peak negative influence ordinate $\eta_{max}^-$ and load location.
  - Evaluates positive influence area $A^+ = \int \eta^+ dx$ and negative influence area $A^- = \int \eta^- dx$ via sign-crossing integration, enabling instantaneous live load placement calculations for maximum sagging and hogging effects.
- **High-Contrast Filled Area Canvas:** Generates publication-ready Plotly visualizations displaying positive live load regions in filled vibrant blue (`#2980b9`), negative regions in filled coral red (`#c0392b`), zero baseline, and peak annotations.
- **Kinematic Stability Engine:** Detects singular stiffness matrices and rigid-body mechanisms prior to load stepping using condition number screening $\kappa(K_{ff}) \ge 10^{13}$, gracefully displaying informative structural alerts without halting the Julia runtime.

---

## 2. Mathematical Backend: Direct Stiffness Method (DSM)

### 2.1 Element Stiffness Formulation
Each node $i$ has 3 degrees of freedom in global coordinates:
$$\mathbf{D}_i = \begin{bmatrix} U_{xi} & U_{yi} & \Theta_{zi} \end{bmatrix}^T$$

For an element $e$ connecting start node $j$ $(X_j, Y_j)$ to end node $k$ $(X_k, Y_k)$ with length $L = \sqrt{(X_k - X_j)^2 + (Y_k - Y_j)^2}$ and direction cosines $c = (X_k - X_j)/L$, $s = (Y_k - Y_j)/L$:

The local stiffness matrix $\mathbf{k}'$ ($6 \times 6$) is:
$$\mathbf{k}' = \begin{bmatrix}
\frac{EA}{L} & 0 & 0 & -\frac{EA}{L} & 0 & 0 \\
0 & \frac{12EI}{L^3} & \frac{6EI}{L^2} & 0 & -\frac{12EI}{L^3} & \frac{6EI}{L^2} \\
0 & \frac{6EI}{L^2} & \frac{4EI}{L} & 0 & -\frac{6EI}{L^2} & \frac{2EI}{L} \\
-\frac{EA}{L} & 0 & 0 & \frac{EA}{L} & 0 & 0 \\
0 & -\frac{12EI}{L^3} & -\frac{6EI}{L^2} & 0 & \frac{12EI}{L^3} & -\frac{6EI}{L^2} \\
0 & \frac{6EI}{L^2} & \frac{2EI}{L} & 0 & -\frac{6EI}{L^2} & \frac{4EI}{L}
\end{bmatrix}$$

The 2D coordinate transformation matrix $\mathbf{T}$ ($6 \times 6$) is:
$$\mathbf{T} = \begin{bmatrix}
c & s & 0 & 0 & 0 & 0 \\
-s & c & 0 & 0 & 0 & 0 \\
0 & 0 & 1 & 0 & 0 & 0 \\
0 & 0 & 0 & c & s & 0 \\
0 & 0 & 0 & -s & c & 0 \\
0 & 0 & 0 & 0 & 0 & 1
\end{bmatrix}$$

The element stiffness in global coordinates is assembled into the system stiffness matrix $\mathbf{K}$:
$$\mathbf{k}_g = \mathbf{T}^T \mathbf{k}' \mathbf{T}$$

### 2.2 Moving In-Span Unit Load & Equivalent Nodal Loads
When a vertical unit load ($P_X = 0, P_Y = -1$) is placed at distance $a$ from the element start node ($b = L - a$):
1. **Local Force Decomposition:**
   $$P_{x'} = -s, \quad P_{y'} = -c$$
2. **Fixed-End Actions ($\mathbf{f}^{FEA}_{loc}$):**
   - Axial:
     $$N_j^{FEA} = -P_{x'} \frac{b}{L}, \quad N_k^{FEA} = -P_{x'} \frac{a}{L}$$
   - Transverse (Hermite cubic shear and moment):
     $$V_j^{FEA} = -P_{y'} \frac{b^2(3a + b)}{L^3}, \quad M_j^{FEA} = -P_{y'} \frac{a b^2}{L^2}$$
     $$V_k^{FEA} = -P_{y'} \frac{a^2(a + 3b)}{L^3}, \quad M_k^{FEA} = +P_{y'} \frac{a^2 b}{L^2}$$
3. **Equivalent Global Nodal Forces:**
   $$\mathbf{F}^{eq}_{glob} = -\mathbf{T}^T \mathbf{f}^{FEA}_{loc}$$
   These are applied directly to the global load vector at nodes $j$ and $k$.
4. **Global Displacement Solution:**
   $$\mathbf{K}_{ff} \mathbf{U}_f = \mathbf{F}_f^{eq}$$
   $$\mathbf{U} = \begin{bmatrix} \mathbf{U}_f \\ \mathbf{0}_r \end{bmatrix}$$

### 2.3 Internal Section Forces & Discontinuity Jumps
For any cross-section located at distance $x \in [0, L]$ along the target element:
$$\mathbf{f}'_{true} = \mathbf{k}' \mathbf{T} \mathbf{U}_{elem} + \mathbf{f}^{FEA}_{loc}$$
Considering the free-body segment $[0, x]$ with in-span load indicator $\mathcal{H}(x - a)$:
- **Axial Force (Tension +):**
  $$N(x) = -f'_{true, 1} - P_{x'} \cdot \mathcal{H}(x - a)$$
- **Shear Force (Left upward +):**
  $$V(x) = f'_{true, 2} + P_{y'} \cdot \mathcal{H}(x - a)$$
- **Bending Moment (Sagging +):**
  $$M(x) = f'_{true, 2} \cdot x - f'_{true, 3} + P_{y'} (x - a) \cdot \mathcal{H}(x - a)$$

As the moving unit load passes through the target section ($a \to x$), the shear influence ordinate undergoes an exact mathematical unit jump of $1.0$, which is faithfully captured and visualized by the engine.

---

## 3. Project File Structure

```
ILD_Generator_final/
├── app.jl               # Main Dash.jl enterprise web application & callbacks
├── backend.jl           # Direct Stiffness Method (DSM) engine, parsers & ILD stepper
├── plotting.jl          # PlotlyBase structural model & high-contrast ILD visualizers
├── Project.toml         # Julia project dependencies (Dash, DashBootstrapComponents, PlotlyBase)
├── Manifest.toml        # Pinned lockfile ensuring 100% reproducible environments
├── test_backend.jl      # Backend unit test suite (Continuous beam & Portal frame)
├── test_unstable.jl     # Stability & singularity condition test suite
└── README.md            # Comprehensive documentation
```

---

## 4. Running the Application

### Prerequisites:
- Julia 1.10+ or 1.12+ (installed and accessible in PATH).

### Launching the Web App:
```powershell
# Navigate to the project root directory
cd c:\Users\baibh\OneDrive\Documents\ILD_Generator_final

# Start the Dash web server
julia --project=. app.jl
```

Once launched, open your browser and navigate to:
```
http://127.0.0.1:8050
```

---

## 5. Built-in Structural Presets

### Continuous Beam Presets:
1. **3-Span Highway Bridge:** $L = [8.0, 12.0, 8.0]\,\text{m}$, Pin at Node 1, Rollers at Nodes 2, 3, 4.
2. **2-Span Symmetrical Beam:** $L = [6.0, 6.0]\,\text{m}$, Pin at Node 1, Rollers at Nodes 2, 3.
3. **Propped Cantilever:** $L = 8.0\,\text{m}$, Fixed at Node 1, Roller at Node 2.
4. **Overhanging Beam:** $L = [3.0, 10.0, 3.0]\,\text{m}$, Pin at Node 2, Roller at Node 3.

### 2D Rigid Frame Presets:
1. **Single-Bay Industrial Portal Frame:** Height $H = 4.0\,\text{m}$, Span $L = 6.0\,\text{m}$, Fixed column bases at Nodes 1 and 4, Deck load path along Girder 2–3.
2. **Two-Bay Bridge Pier & Bent:** Total span $16.0\,\text{m}$, Column height $5.0\,\text{m}$, Fixed bases at Nodes 1, 3, 5, Deck load path across continuous girder 2–4–6.
3. **Gable / Pitched Roof Rigid Frame:** Ridge height $6.0\,\text{m}$, Eaves height $4.0\,\text{m}$, Span $10.0\,\text{m}$, Deck path across rafters.

---

## 6. Verification and Testing

Execute the test suites to verify mechanical correctness and singularity detection:
```powershell
julia --project=. test_backend.jl
julia --project=. test_unstable.jl
```
All tests execute deterministically with zero errors.
