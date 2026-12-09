"""
================================================================================
AeroBeam / FrameILD Studio - Executive & Educational Presentation Generator
Generates a polished 12-slide presentation that is intuitive, clear, and focused
on core concepts with minimal technical/mathematical clutter, while explicitly
naming each structural engineering METHOD USED.
================================================================================
"""

import os
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN
from pptx.enum.shapes import MSO_SHAPE

# ------------------------------------------------------------------------------
# COLOR PALETTE (Clean, Modern Engineering Theme)
# ------------------------------------------------------------------------------
COLOR_NAVY_DARK    = RGBColor(27, 42, 71)     # #1B2A47 - Headers & main titles
COLOR_SLATE_HEADER = RGBColor(44, 62, 80)     # #2C3E50 - Card header bars
COLOR_ACCENT_BLUE  = RGBColor(41, 128, 185)   # #2980B9 - Primary blue
COLOR_ACCENT_TEAL  = RGBColor(22, 160, 133)   # #16A085 - Accents & deck highlights
COLOR_ACCENT_CORAL = RGBColor(192, 57, 43)    # #C0392B - Alerts / Red highlights
COLOR_BG_LIGHT     = RGBColor(248, 250, 252)  # #F8FAFC - Clean canvas background
COLOR_WHITE        = RGBColor(255, 255, 255)  # Pure white card fill
COLOR_BORDER_LIGHT = RGBColor(226, 232, 240)  # #E2E8F0 - Subtle card borders
COLOR_TEXT_BODY    = RGBColor(51, 65, 85)     # #334155 - Crisp dark slate text
COLOR_TEXT_MUTED   = RGBColor(100, 116, 139)  # #64748B - Subtitles & footer text
COLOR_TEXT_LIGHT   = RGBColor(241, 245, 249)  # #F1F5F9 - Light text for dark cards

FONT_HEADING = "Segoe UI"
FONT_BODY    = "Segoe UI"

# ------------------------------------------------------------------------------
# INITIALIZE PRESENTATION (Widescreen 16:9)
# ------------------------------------------------------------------------------
prs = Presentation()
prs.slide_width = Inches(13.333)
prs.slide_height = Inches(7.5)
blank_layout = prs.slide_layouts[6]

# ------------------------------------------------------------------------------
# LAYOUT & DECORATION HELPERS (ENLARGED TYPOGRAPHY)
# ------------------------------------------------------------------------------
def set_slide_background(slide):
    """Sets a clean, distraction-free background."""
    bg = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, 0, 0, Inches(13.333), Inches(7.5))
    bg.fill.solid()
    bg.fill.fore_color.rgb = COLOR_BG_LIGHT
    bg.line.fill.background()
    return bg

def add_header(slide, category: str, title: str):
    """Adds a prominent header banner with larger category tracker and slide title."""
    header_box = slide.shapes.add_shape(
        MSO_SHAPE.RECTANGLE, 0, 0, Inches(13.333), Inches(1.22)
    )
    header_box.fill.solid()
    header_box.fill.fore_color.rgb = COLOR_NAVY_DARK
    header_box.line.fill.background()

    tb = slide.shapes.add_textbox(Inches(0.9), Inches(0.14), Inches(11.5), Inches(0.98))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.margin_left = tf.margin_top = tf.margin_right = tf.margin_bottom = 0

    p_cat = tf.paragraphs[0]
    p_cat.text = category.upper()
    p_cat.font.name = FONT_HEADING
    p_cat.font.size = Pt(11)
    p_cat.font.bold = True
    p_cat.font.color.rgb = COLOR_ACCENT_BLUE
    p_cat.space_after = Pt(3)

    p_title = tf.add_paragraph()
    p_title.text = title
    p_title.font.name = FONT_HEADING
    p_title.font.size = Pt(23)
    p_title.font.bold = True
    p_title.font.color.rgb = COLOR_WHITE

def add_footer(slide, current_idx: int, total_count: int = 12):
    """Adds a subtle bottom footer rule, project title, and slide number."""
    line = slide.shapes.add_shape(
        MSO_SHAPE.RECTANGLE, Inches(0.9), Inches(6.92), Inches(11.533), Inches(0.015)
    )
    line.fill.solid()
    line.fill.fore_color.rgb = COLOR_BORDER_LIGHT
    line.line.fill.background()

    tb = slide.shapes.add_textbox(Inches(0.9), Inches(6.98), Inches(11.533), Inches(0.38))
    tf = tb.text_frame
    tf.margin_left = tf.margin_top = tf.margin_right = tf.margin_bottom = 0

    p = tf.paragraphs[0]
    p.text = "AeroBeam / FrameILD Studio • Structural Influence Line Analysis"
    p.font.name = FONT_BODY
    p.font.size = Pt(10)
    p.font.color.rgb = COLOR_TEXT_MUTED

    p_num = tf.add_paragraph()
    p_num.text = f"{current_idx} / {total_count}"
    p_num.font.name = FONT_BODY
    p_num.font.size = Pt(10)
    p_num.font.bold = True
    p_num.font.color.rgb = COLOR_ACCENT_BLUE
    p_num.alignment = PP_ALIGN.RIGHT

def create_card(slide, left, top, width, height, title: str = "", title_color=COLOR_SLATE_HEADER):
    """Creates a clean white card container with enlarged title and ample padding."""
    card = slide.shapes.add_shape(
        MSO_SHAPE.ROUNDED_RECTANGLE, left, top, width, height
    )
    card.fill.solid()
    card.fill.fore_color.rgb = COLOR_WHITE
    card.line.color.rgb = COLOR_BORDER_LIGHT
    card.line.width = Pt(1)

    if title:
        header_bar = slide.shapes.add_shape(
            MSO_SHAPE.RECTANGLE, left, top, width, Inches(0.60)
        )
        header_bar.fill.solid()
        header_bar.fill.fore_color.rgb = title_color
        header_bar.line.fill.background()

        tb_head = slide.shapes.add_textbox(left + Inches(0.25), top + Inches(0.12), width - Inches(0.5), Inches(0.38))
        tf_head = tb_head.text_frame
        tf_head.word_wrap = True
        tf_head.margin_left = tf_head.margin_top = tf_head.margin_right = tf_head.margin_bottom = 0

        p = tf_head.paragraphs[0]
        p.text = title
        p.font.name = FONT_HEADING
        p.font.size = Pt(15)
        p.font.bold = True
        p.font.color.rgb = COLOR_WHITE

        content_top = top + Inches(0.75)
        content_height = height - Inches(0.90)
    else:
        content_top = top + Inches(0.25)
        content_height = height - Inches(0.5)

    tb_content = slide.shapes.add_textbox(left + Inches(0.28), content_top, width - Inches(0.56), content_height)
    tf_content = tb_content.text_frame
    tf_content.word_wrap = True
    tf_content.margin_left = tf_content.margin_top = tf_content.margin_right = tf_content.margin_bottom = 0
    return tf_content

def add_bullet(tf, lead_bold: str, body_text: str, pt_size: int = 14, space_after: int = 12):
    """Adds an enlarged, clear bullet point with bold lead-in and no mathematical clutter."""
    p = tf.add_paragraph() if len(tf.paragraphs[0].text) > 0 else tf.paragraphs[0]
    p.space_after = Pt(space_after)

    run_bold = p.add_run()
    run_bold.text = "•  " + lead_bold + ": " if lead_bold else "•  "
    run_bold.font.name = FONT_BODY
    run_bold.font.size = Pt(pt_size)
    run_bold.font.bold = True
    run_bold.font.color.rgb = COLOR_NAVY_DARK

    run_body = p.add_run()
    run_body.text = body_text
    run_body.font.name = FONT_BODY
    run_body.font.size = Pt(pt_size)
    run_body.font.bold = False
    run_body.font.color.rgb = COLOR_TEXT_BODY

# ==============================================================================
# SLIDE 1: TITLE SLIDE
# ==============================================================================
s1 = prs.slides.add_slide(blank_layout)
set_slide_background(s1)

hero = s1.shapes.add_shape(MSO_SHAPE.RECTANGLE, 0, 0, Inches(13.333), Inches(4.35))
hero.fill.solid()
hero.fill.fore_color.rgb = COLOR_NAVY_DARK
hero.line.fill.background()

tb = s1.shapes.add_textbox(Inches(1.0), Inches(0.80), Inches(11.333), Inches(3.2))
tf = tb.text_frame
tf.word_wrap = True

p = tf.paragraphs[0]
p.text = "STRUCTURAL ENGINEERING & COMPUTATIONAL ANALYSIS"
p.font.name = FONT_HEADING
p.font.size = Pt(12)
p.font.bold = True
p.font.color.rgb = COLOR_ACCENT_BLUE
p.space_after = Pt(8)

p = tf.add_paragraph()
p.text = "AeroBeam / FrameILD Studio"
p.font.name = FONT_HEADING
p.font.size = Pt(40)
p.font.bold = True
p.font.color.rgb = COLOR_WHITE
p.space_after = Pt(10)

p = tf.add_paragraph()
p.text = "Automated Influence Lines for Continuous Beams & 2D Frames"
p.font.name = FONT_HEADING
p.font.size = Pt(18)
p.font.color.rgb = COLOR_TEXT_LIGHT
p.space_after = Pt(12)

p = tf.add_paragraph()
p.text = "Methods: Direct Stiffness Method (DSM)  •  Müller-Breslau Principle  •  Live Load Envelopes"
p.font.name = FONT_BODY
p.font.size = Pt(13)
p.font.color.rgb = COLOR_ACCENT_TEAL

# Metadata Panel
c_auth = s1.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(1.0), Inches(4.75), Inches(11.333), Inches(1.85))
c_auth.fill.solid()
c_auth.fill.fore_color.rgb = COLOR_WHITE
c_auth.line.color.rgb = COLOR_BORDER_LIGHT
tf_a = c_auth.text_frame
tf_a.margin_left = Inches(0.4)
tf_a.margin_top = Inches(0.32)

p = tf_a.paragraphs[0]
p.text = "PRESENTER & AUTHOR"
p.font.name = FONT_HEADING
p.font.size = Pt(11)
p.font.bold = True
p.font.color.rgb = COLOR_TEXT_MUTED
p.space_after = Pt(4)

p = tf_a.add_paragraph()
p.text = "[Your Name / Structural Engineer]"
p.font.name = FONT_HEADING
p.font.size = Pt(18)
p.font.bold = True
p.font.color.rgb = COLOR_NAVY_DARK
p.space_after = Pt(4)

p = tf_a.add_paragraph()
p.text = "Civil & Structural Engineering • Bridge & Frame Analysis"
p.font.name = FONT_BODY
p.font.size = Pt(13)
p.font.color.rgb = COLOR_TEXT_BODY

# ==============================================================================
# SLIDE 2: WHAT IS AN INFLUENCE LINE DIAGRAM?
# ==============================================================================
s2 = prs.slides.add_slide(blank_layout)
set_slide_background(s2)
add_header(s2, "Structural Fundamentals", "What is an Influence Line Diagram (ILD)?")
add_footer(s2, 2)

c1 = create_card(s2, Inches(0.9), Inches(1.45), Inches(5.6), Inches(5.1), "The Moving Vehicle Problem")
add_bullet(c1, "Moving Loads vs Static Loads", "Bridges carry moving cars, trucks, and trains. Because vehicles move constantly, their worst-case stopping position is not obvious by inspection.")
add_bullet(c1, "Tracking One Specific Section", "Unlike a standard bending moment diagram (which plots forces along the whole bridge for fixed loads), an ILD tracks ONE chosen point as a unit load rolls across the deck.")
add_bullet(c1, "Design Code Requirement", "Bridge standards (AASHTO, Eurocode, IRC) require influence lines to identify the exact vehicle axle placement that produces maximum stress.")

c2 = create_card(s2, Inches(6.8), Inches(1.45), Inches(5.6), Inches(5.1), "How Engineers Solve It")
add_bullet(c2, "Traditional Hand Calculations", "Classic techniques like the Three-Moment Equation or Moment Distribution take hours of manual effort for indeterminate structures.")
add_bullet(c2, "Method Used: Direct Stiffness Method", "Replaces manual approximations with modern computer matrix analysis to solve multi-span bridges in milliseconds.")
add_bullet(c2, "Guaranteed Critical Safety", "Instantly discovers critical checkerboard span loadings and lateral frame sway that are impossible to predict by intuition alone.")

# ==============================================================================
# SLIDE 3: PROJECT OVERVIEW & CAPABILITIES
# ==============================================================================
s3 = prs.slides.add_slide(blank_layout)
set_slide_background(s3)
add_header(s3, "System Capabilities", "Project Overview: What AeroBeam Studio Does")
add_footer(s3, 3)

c1 = create_card(s3, Inches(0.9), Inches(1.45), Inches(5.6), Inches(5.1), "Two Core Structural Modes", COLOR_NAVY_DARK)
add_bullet(c1, "Continuous Beams Module", "Handles multi-span continuous highway bridges, overhanging cantilevers, and propped spans with customizable lengths and supports.")
add_bullet(c1, "2D Rigid Frames Module", "Analyzes single-bay and multi-bay industrial portal bents, bridge piers, and pitched roof frames.")
add_bullet(c1, "Full Force Suite", "Generates influence lines for Bending Moments, Shear Forces, Axial Thrust, and Foundation Reactions.")

c2 = create_card(s3, Inches(6.8), Inches(1.45), Inches(5.6), Inches(5.1), "Key Capabilities & Tools", COLOR_ACCENT_BLUE)
add_bullet(c2, "Method Used: Direct Stiffness Solver", "Built on first-principles structural mechanics—ensuring exact force equilibrium across every joint.")
add_bullet(c2, "Dual Synchronized Visualizer", "Interactive structural geometry plot paired with color-shaded influence diagrams and live cursor inspections.")
add_bullet(c2, "Pre-Loaded Bridge Presets", "Includes ready-to-use standard templates: 3-span bridges, symmetrical beams, portal frames, and gable bents.")

# ==============================================================================
# SLIDE 4: HOW IT WORKS: 4 SIMPLE STEPS
# ==============================================================================
s4 = prs.slides.add_slide(blank_layout)
set_slide_background(s4)
add_header(s4, "User Workflow", "How the Analysis Works in 4 Simple Steps")
add_footer(s4, 4)

col_w = Inches(2.7)
h_step = Inches(5.1)
top_pos = Inches(1.45)

# Step 1
c_s1 = create_card(s4, Inches(0.9), top_pos, col_w, h_step, "1. Choose Structure", COLOR_NAVY_DARK)
add_bullet(c_s1, "Select Mode", "Pick Continuous Beam or 2D Rigid Frame.", pt_size=13)
add_bullet(c_s1, "Define Spans", "Enter span lengths or load a pre-built bridge template.", pt_size=13)
add_bullet(c_s1, "Member Props", "Adjust material stiffness (E, A, I) if needed.", pt_size=13)

# Step 2
c_s2 = create_card(s4, Inches(3.8), top_pos, col_w, h_step, "2. Set Supports", COLOR_SLATE_HEADER)
add_bullet(c_s2, "Assign Restraints", "Designate Pin, Roller, or Fixed supports at joints.", pt_size=13)
add_bullet(c_s2, "Auto Protection", "Automatically prevents sliding if only rollers are selected.", pt_size=13)

# Step 3
c_s3 = create_card(s4, Inches(6.7), top_pos, col_w, h_step, "3. Set Deck Path", COLOR_ACCENT_BLUE)
add_bullet(c_s3, "Traffic Corridor", "Define where moving vehicle wheels travel.", pt_size=13)
add_bullet(c_s3, "Flexible Decks", "Handles horizontal bridge decks and sloped roof rafters.", pt_size=13)

# Step 4
c_s4 = create_card(s4, Inches(9.6), top_pos, col_w, h_step, "4. View Results", COLOR_ACCENT_TEAL)
add_bullet(c_s4, "Target Section", "Choose force type and distance x from left in that span.", pt_size=13)
add_bullet(c_s4, "Immediate Design", "Inspect peak ordinates, shaded live load areas, and critical forces.", pt_size=13)

# ==============================================================================
# SLIDE 5: CONTINUOUS BEAMS: BEHAVIOR & METHODS
# ==============================================================================
s5 = prs.slides.add_slide(blank_layout)
set_slide_background(s5)
add_header(s5, "Beam Behavior", "Continuous Beams: Behavior & Key Shapes")
add_footer(s5, 5)

c1 = create_card(s5, Inches(0.9), Inches(1.45), Inches(5.6), Inches(5.1), "Method: Euler-Bernoulli Flexure", COLOR_SLATE_HEADER)
add_bullet(c1, "Method Name", "Euler-Bernoulli Elastic Beam Theory.")
add_bullet(c1, "Physical Concept", "The standard engineering model for slender beams, relating bending moments directly to bridge curvature.")
add_bullet(c1, "Span Continuity Effect", "Continuous girders pass bending across intermediate piers. Pushing down on one span causes adjacent spans to arch upward.")
add_bullet(c1, "Step-by-Step Moving Load", "Steps a unit downward load across the bridge deck to record the exact force response at the target section.")

c2 = create_card(s5, Inches(6.8), Inches(1.45), Inches(5.6), Inches(5.1), "Visual Signatures to Look For", COLOR_NAVY_DARK)
add_bullet(c2, "Support Reaction Signature", "A support reaction reaches its peak value of exactly 1.0 when the load is directly over the pier, and drops to zero at other piers.")
add_bullet(c2, "Shear Force Jump", "Displays the classic vertical unit step jump as the moving load rolls across the cut section.")
add_bullet(c2, "Bending Moment Apex", "Forms a clear triangular peak at the target location, smoothly curving into negative hogging over adjacent piers.")

# ==============================================================================
# SLIDE 6: 2D RIGID FRAMES: BEHAVIOR & TRANSFORMATION
# ==============================================================================
s6 = prs.slides.add_slide(blank_layout)
set_slide_background(s6)
add_header(s6, "Frame Behavior", "2D Rigid Frames: Sway & Joint Interaction")
add_footer(s6, 6)

c1 = create_card(s6, Inches(0.9), Inches(1.45), Inches(5.6), Inches(5.1), "Method: Coordinate Transformation", COLOR_SLATE_HEADER)
add_bullet(c1, "Method Name", "Coordinate Transformation Method.")
add_bullet(c1, "Joint Movements", "Tracks 3 movements at every joint: horizontal sway, vertical deflection, and joint rotation.")
add_bullet(c1, "Angle Conversion", "Uses member tilt angles to seamlessly translate local forces into global structure coordinates.")
add_bullet(c1, "Rigid Corners", "Locked joints ensure girders and columns rotate together, transferring vertical deck loads into horizontal column thrust.")

c2 = create_card(s6, Inches(6.8), Inches(1.45), Inches(5.6), Inches(5.1), "Method: Parametric Deck Stepper", COLOR_ACCENT_BLUE)
add_bullet(c2, "Method Name", "Parametric Load Path Traversal.")
add_bullet(c2, "Custom Traffic Decks", "Steps traffic smoothly across connected joints along horizontal bridge decks or sloping gable rafters.")
add_bullet(c2, "Gravity Load Resolution", "Accurately resolves vertical vehicle weight into axial compression and transverse bending along inclined members.")
add_bullet(c2, "Full Foundation Checks", "Evaluates horizontal kick (thrust), vertical column bearing, and foundation overturning moments.")

# ==============================================================================
# SLIDE 7: PRIMARY SOLVER: DIRECT STIFFNESS METHOD (DSM)
# ==============================================================================
s7 = prs.slides.add_slide(blank_layout)
set_slide_background(s7)
add_header(s7, "Core Solver", "The Direct Stiffness Method (DSM) Engine")
add_footer(s7, 7)

c1 = create_card(s7, Inches(0.9), Inches(1.45), Inches(5.6), Inches(5.1), "How the Matrix Solver Works", COLOR_NAVY_DARK)
add_bullet(c1, "Method Name", "Direct Stiffness Method (Displacement Formulation).")
add_bullet(c1, "Industry Standard", "The same reliable matrix finite-element formulation used by professional civil engineering software worldwide.")
add_bullet(c1, "Member Resistance", "Combines member resistance against axial stretching/compression and flexural bending into a clean local relationship.")
add_bullet(c1, "Master Structure Assembly", "Assembles all individual member contributions into a unified stiffness model representing the complete building or bridge.")

c2 = create_card(s7, Inches(6.8), Inches(1.45), Inches(5.6), Inches(5.1), "Fast & Accurate Solution", COLOR_SLATE_HEADER)
add_bullet(c2, "Method Name", "Boundary Restraint Partitioning.")
add_bullet(c2, "Applying Supports", "Locks restrained foundations and solves for unrestrained joint movements in a fraction of a millisecond.")
add_bullet(c2, "Instant Calculation", "Solves the full structure at dozens of load steps in real time with zero noticeable lag.")
add_bullet(c2, "Reactions & Internal Forces", "Directly recovers internal shears, moments, and foundation reaction forces from calculated joint displacements.")

# ==============================================================================
# SLIDE 8: MOVING LOAD MECHANICS: FIXED-END ACTIONS
# ==============================================================================
s8 = prs.slides.add_slide(blank_layout)
set_slide_background(s8)
add_header(s8, "Load Mechanics", "Moving Load Mechanics: Fixed-End Actions")
add_footer(s8, 8)

c1 = create_card(s8, Inches(0.9), Inches(1.45), Inches(5.6), Inches(5.1), "Method: Fixed-End Actions (FEA)", COLOR_NAVY_DARK)
add_bullet(c1, "Method Name", "Fixed-End Actions Formulation.")
add_bullet(c1, "Loads Between Joints", "When vehicle wheels stop in the middle of a span, they do not land directly on joints. Fixed-End Actions resolve this cleanly.")
add_bullet(c1, "Clamping Forces", "Calculates the exact clamping forces exerted by the beam ends to maintain complete structural equilibrium.")
add_bullet(c1, "Transfer to Joints", "Transfers equivalent forces to adjacent joints so the overall structure responds authentically to moving traffic.")

c2 = create_card(s8, Inches(6.8), Inches(1.45), Inches(5.6), Inches(5.1), "Method: Principle of Superposition", COLOR_ACCENT_BLUE)
add_bullet(c2, "Method Name", "Principle of Superposition.")
add_bullet(c2, "Combining Forces", "Total internal force at any point = overall frame joint displacement response + local span bending effect.")
add_bullet(c2, "Exact Distance x", "Calculates true internal forces at the user's specified distance x from the left end of the element.")
add_bullet(c2, "Sharp Peak Resolution", "Accurately captures sharp peak moments and shear jump steps without any artificial smoothing.")

# ==============================================================================
# SLIDE 9: READING THE ILD VISUALIZATION
# ==============================================================================
s9 = prs.slides.add_slide(blank_layout)
set_slide_background(s9)
add_header(s9, "Visual Guide", "How to Read the Influence Line Diagram")
add_footer(s9, 9)

c1 = create_card(s9, Inches(0.9), Inches(1.45), Inches(5.6), Inches(5.1), "Color-Coded Shaded Areas", COLOR_NAVY_DARK)
add_bullet(c1, "Positive Regions (Shaded Blue)", "Where vehicle loads produce positive effects: sagging bending moments, tension in the bottom flange, or downward pier bearing.")
add_bullet(c1, "Negative Regions (Shaded Red)", "Where vehicle loads produce negative effects: hogging bending moments over piers, tension in top flange, or uplift.")
add_bullet(c1, "Zero Baseline", "A distinct baseline clearly marks neutral points where loads produce zero effect at the target section.")
add_bullet(c1, "True 1:1 Scale", "The structural diagram maintains natural geometric proportions without stretching or visual distortion.")

c2 = create_card(s9, Inches(6.8), Inches(1.45), Inches(5.6), Inches(5.1), "Interactive Visual Tools", COLOR_ACCENT_CORAL)
add_bullet(c2, "Automatic Peak Badges", "Highlighted callouts automatically pinpoint the maximum positive (Max +) and minimum negative (Min -) peaks.")
add_bullet(c2, "Target Section Marker", "An orange diamond badge marks the exact cut section distance x on the structural model.")
add_bullet(c2, "Standard Support Symbols", "Familiar symbols show Pin (triangles), Roller (circles), and Fixed (squares) foundations.")
add_bullet(c2, "Live Tooltips", "Hover your cursor anywhere along the curve to inspect vehicle position in meters and the exact influence value.")

# ==============================================================================
# SLIDE 10: TRAFFIC LOAD APPLICATION: INTEGRATING AREAS
# ==============================================================================
s10 = prs.slides.add_slide(blank_layout)
set_slide_background(s10)
add_header(s10, "Practical Sizing", "Placing Real Traffic Loads on Bridges")
add_footer(s10, 10)

c1 = create_card(s10, Inches(0.9), Inches(1.45), Inches(5.6), Inches(5.1), "Truck Axles & The Physical Shape")
add_bullet(c1, "Method Used: Müller-Breslau Principle", "Explains the physical shape: the influence line matches the exact deflected shape the bridge takes when the target section is released.")
add_bullet(c1, "Heaviest Wheel Rule", "To find maximum stress, place the heaviest vehicle axle directly on the highest peak of the influence line.")
add_bullet(c1, "Multiple Axle Convoys", "Multiply each axle weight by the curve height under it and sum them up to find the total vehicle impact.")

c2 = create_card(s10, Inches(6.8), Inches(1.45), Inches(5.6), Inches(5.1), "Method: Trapezoidal Area Integration")
add_bullet(c2, "Method Name", "Trapezoidal Quadrature Integration.")
add_bullet(c2, "Continuous Traffic Loads", "Real bridges carry continuous lanes of cars. Total force = traffic load per meter × total area under the curve.")
add_bullet(c2, "Positive Design Area (A⁺)", "The area under blue curves governs maximum positive design actions (e.g. midspan sagging reinforcement).")
add_bullet(c2, "Negative Design Area (A⁻)", "The area under red curves governs maximum negative design actions (e.g. pier top reinforcement).")

# ==============================================================================
# SLIDE 11: STABILITY & USER SAFETY
# ==============================================================================
s11 = prs.slides.add_slide(blank_layout)
set_slide_background(s11)
add_header(s11, "Engineering Reliability", "Stability Checks & Computational Safety")
add_footer(s11, 11)

c1 = create_card(s11, Inches(0.9), Inches(1.45), Inches(5.6), Inches(5.1), "Method: Mechanism & Stability Check", COLOR_ACCENT_CORAL)
add_bullet(c1, "Method Name", "Matrix Stability & Condition Screening.")
add_bullet(c1, "The Unstable Mechanism Problem", "If a model lacks sufficient support restraints or has floating joints, the structure can collapse or slide freely like a mechanism.")
add_bullet(c1, "Step-0 Pre-Flight Check", "Automatically tests structural stability before attempting moving load calculations.")
add_bullet(c1, "Helpful Feedback Alerts", "Catches missing foundations instantly and displays friendly, actionable guidance instead of freezing or crashing.")

c2 = create_card(s11, Inches(6.8), Inches(1.45), Inches(5.6), Inches(5.1), "Reliable User Experience", COLOR_NAVY_DARK)
add_bullet(c2, "Always Ready to Explore", "Launches with complete, pre-solved structural examples so users can start experimenting immediately.")
add_bullet(c2, "Protected Input Handling", "Safely guards against typos, negative numbers, or invalid span indices with helpful tooltips.")
add_bullet(c2, "Instant Reactivity", "Moving sliders or switching presets updates calculations in milliseconds for a smooth interactive experience.")

# ==============================================================================
# SLIDE 12: SUMMARY & ENGINEERING VALUE
# ==============================================================================
s12 = prs.slides.add_slide(blank_layout)
set_slide_background(s12)
add_header(s12, "Summary & Value", "Summary & Practical Engineering Value")
add_footer(s12, 12)

c1 = create_card(s12, Inches(0.9), Inches(1.45), Inches(5.6), Inches(5.1), "Core Methods Used (At a Glance)", COLOR_NAVY_DARK)
add_bullet(c1, "Direct Stiffness Method (DSM)", "High-performance matrix displacement solver ensuring rigorous structural equilibrium.")
add_bullet(c1, "Müller-Breslau Principle", "Classic engineering principle providing intuitive physical meaning to influence lines.")
add_bullet(c1, "Fixed-End Actions (FEA)", "Exact internal force recovery for vehicle wheels stopped between structural joints.")
add_bullet(c1, "Trapezoidal Quadrature", "Rapid numerical integration of positive and negative live load influence areas.")

c2 = create_card(s12, Inches(6.8), Inches(1.45), Inches(5.6), Inches(5.1), "Practical Engineering Value", COLOR_ACCENT_BLUE)
add_bullet(c2, "Bridges & Girders", "Eliminates tedious hand calculations when finding governing truck positions on multi-span bridges.")
add_bullet(c2, "Classroom & Concept Learning", "Helps students and engineers visually understand continuous span action and frame sway.")
add_bullet(c2, "Interactive Sizing", "Directly computes worst-case live load envelopes for dead load, lane load, and truck axle weights.")
add_bullet(c2, "Web & Cloud Ready", "Runs anywhere in any modern browser with instant zero-install deployment.")

# ------------------------------------------------------------------------------
# SAVE PRESENTATIONS SAFELY
# ------------------------------------------------------------------------------
filenames = [
    "ILD_Project_Presentation.pptx",
    "ILD_Project_Presentation_Simplified.pptx",
    "ILD_Project_Presentation_LargeFont.pptx",
    "ILD_Project_Presentation_Clean.pptx"
]

saved_any = False
for fname in filenames:
    try:
        prs.save(fname)
        print(f"Successfully generated and saved: {os.path.abspath(fname)}")
        saved_any = True
    except PermissionError:
        print(f"Notice: '{fname}' is currently open in PowerPoint and locked. Trying next filename.")
    except Exception as e:
        print(f"Error saving '{fname}': {e}")

if not saved_any:
    alt_name = "ILD_Project_Presentation_Updated.pptx"
    prs.save(alt_name)
    print(f"Successfully saved to: {os.path.abspath(alt_name)}")
