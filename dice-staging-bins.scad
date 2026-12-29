// Dice staging bins: Gridfinity bins that hold dice in V-troughs.
//
// Design spec: dice-staging-bins-spec.org.  Each lane is a 90 degree V that a
// die sits in edge-down, so it self-centers and can only slide along the lane.
// Lanes run along X and sit side by side across Y, so position k in every
// lane is the same model.  A peg (a 1.75mm filament offcut) in the row of
// holes along the +Y side marks the first dead row for every lane at once.
//
// A bin is described only by dice counts:
//
//   lanes  List of lanes, from -Y to +Y.  Each lane is a list of segment
//          sizes, filled from the closed end at -X and separated by dividers.
//          Every lane ends in its own scoop ramp toward +X.
//   pegs   Whether to add the row of casualty-peg holes along +Y.  Needs
//          every lane to be one segment of the same size.
//
//   20 dice, 10 per lane, pegs   lanes = [[10], [10]]       pegs = true
//   2x3 block plus extras        lanes = [[3, 1], [3, 2]]   pegs = false
//   A single die                 lanes = [[1]]              pegs = false
//
// Footprint and height are computed from the counts.  When the geometry does
// not work, an assert fails the render and names the values involved.
//
// trough_tilt leans every V the same way: the wall toward -Y gets shallower
// and the wall toward +Y steeper.  Tilted dice can nest closer, so lanes pack
// tighter.  lane_pitch defaults to the tightest spacing that keeps die_gap
// between dice in neighboring lanes.
//
// stacking_lip adds walls and a Gridfinity stacking lip.  The walls are just
// tall enough that a bin stacked on top rests on the lip and on the dice.
//
// lid adds a sliding lid, printed as its own part with mode="lid".  The bin's
// +X end is left open above the lid, and the lid slides in there, under the
// stacking lip, on a ledge along each long wall.  The lid's trailing end
// stands up to complete that end's lip, and is the handle to pull it by.
// Closed, the lid roofs every die.  Pulled out part way, it uncovers rows
// from the closed end, and a detent stops it at each row.  The lid also puts
// a low rib between positions.  A die under the lid cannot lift over a rib,
// so it cannot slide out when the bin is tipped to cast the open rows.
//
// Command line.  --D defines a variable and --o names the output file.
//
//   openscad --hardwarnings --D 'lanes=[[10],[10]]' --o out/2x10.stl dice-staging-bins.scad
//   openscad --hardwarnings --D 'lid=true' --o out/2x10-lidded.stl dice-staging-bins.scad
//   openscad --hardwarnings --D 'lid=true' --D 'mode="lid"' --o out/2x10-lid.stl dice-staging-bins.scad
//   openscad --hardwarnings --D 'mode="coupon"' --o out/coupon.stl dice-staging-bins.scad
//   openscad --D 'show_dice=true' --D 'show_stacked_bin=true' --imgsize=1200,900 \
//     --viewall --autocenter --o out/2x10-iso.png dice-staging-bins.scad
//   openscad --D 'mode="section"' --camera=0,0,0,0,0,0,200 --viewall --autocenter \
//     --projection=ortho --imgsize=1200,900 --o out/2x10-section.png dice-staging-bins.scad
//
// Other files can `use` this one and call dice_bin(lanes, pegs).
//
// Requires gridfinity-rebuilt-openscad checked out next to this repository.
// From it this file uses gridfinityBase(), the stacking lip wall
// (block_wall() and profile_wall()), and the constants in standard.scad.

include <../gridfinity-rebuilt-openscad/src/core/standard.scad>
use <../gridfinity-rebuilt-openscad/src/core/gridfinity-rebuilt-utility.scad>
use <../gridfinity-rebuilt-openscad/src/core/gridfinity-rebuilt-holes.scad>

/* [Bin] */
// Lanes, from -Y to +Y.  Each lane is a list of segment sizes.  Set with --D.
lanes = [[10], [10]];
// Row of casualty-peg holes along the +Y side.
pegs = true;
// Walls and a stacking lip, sized so a bin on top rests on the lip and dice.
stacking_lip = true;
// A sliding lid, printed on its own with mode="lid".  Needs stacking_lip.
lid = false;

/* [Mode] */
// What to render.
mode = "bin"; // [bin, lid, coupon, section]
// Preview only: show ghost dice and parked pegs.
show_dice = false;
// Preview only: show the feet of a bin stacked on top.
show_stacked_bin = false;
// Preview and section mode: show the lid in the bin.
show_lid = false;
// Rows the shown lid leaves open, counted from the closed end.  0 is closed.
lid_open_rows = 0;
// Section mode: cut across the lanes at position k of the first lane.
section_position = 2;

/* [Die and trough] */
// Die edge length (s).  Measure the real dice.
die_edge = 12; // 0.05
// V depth below the deck (d), measured at the V point.
trough_depth = 7; // 0.1
// Tilt of every V about its lane, in degrees.  The V stays 90 degrees to fit
// the die's edge, but the wall toward -Y gets shallower and the wall toward
// +Y steeper.  0 is the symmetric 45/45 trough.
trough_tilt = 0; // [0:0.5:30]
// Spacing between neighboring V points across Y.  0 picks the tightest
// spacing the checks allow.
lane_pitch = 0; // 0.1
// Gap between dice in neighboring lanes, and between a die and a wall.
die_gap = 0.5; // 0.05
// Extra length per position so rows don't drift away from the peg holes.
position_slack = 0.15; // 0.01

/* [Ends and dividers] */
// Solid wall at the closed end of each lane.
end_wall = 1.5; // 0.1
// Solid block across the V between segments.
divider_width = 1.5; // 0.1
// Ramp from full depth up to the deck at the open end of each lane.
scoop_length = 15; // 0.5

/* [Relief channel] */
// Width of the slot under the V point.
relief_width = 1.6; // 0.1
// How far the slot goes below the V's theoretical point.
relief_depth = 1.0; // 0.1
// Minimum solid floor under the relief, above the Gridfinity base.
floor_min = 1.2; // 0.1

/* [Pegs] */
// Filament diameter used for pegs.
peg_diameter = 1.75; // 0.05
// Gap kept between a standing peg and a die sliding past (c).
peg_clearance = 0.4; // 0.05
// Peg hole diameter.  Tune on the test coupon.
peg_hole_diameter = 1.95; // 0.05
peg_hole_depth = 6; // 0.5
// Minimum solid around a peg hole at the deck.
peg_hole_min_wall = 1.2; // 0.1
// Minimum flat deck between neighboring lanes, and beside the outer lanes.
land_min = 2; // 0.1
// How far a peg stands above the deck.  Must clear the stacking lip.
peg_stand = 6; // 0.5

/* [Stacking] */
// Thickness of the walls under the stacking lip.  The lip's 45 degree
// support covers the rest of its depth.
wall_thickness = 1.2; // 0.1
// Gap between the dice tops and the feet of a stacked bin, for sharp-edged
// dice.  Real dice have rounded edges, so they sit a little lower than this.
// Unused with a lid, which sits between the dice and the stacked bin.
stack_dice_gap = 0; // 0.05

/* [Lid] */
// Thickness of the lid.  The lip holds the lid down by its beveled edges.  A
// thin lid leaves no upright edge below the bevel for the detent bumps.
lid_thickness = 3; // 0.1
// Gap between the dice tops and the lid, for sharp-edged dice.
lid_dice_gap = 0.4; // 0.05
// Gap between the lid and the feet of a bin stacked on top.
lid_top_gap = 0.35; // 0.05
// Gap between the lid and the walls and lip around it.
lid_clearance = 0.25; // 0.05
// Height of the rib across each V between positions.  A die under the lid
// cannot lift over a rib, so it cannot slide out when the bin is tipped.  A
// rounded die edge lets the die lift further, so the rib needs room to spare.
// 0 leaves the lanes smooth.  The test coupon gets ribs too when lid is on.
rib_height = 2; // 0.1
// Slope of each rib's two faces, in degrees from level.  90 is a square step.
// A steeper rib is shorter, and a gentler one guides a dropped die into place.
rib_angle = 60; // [30 : 5 : 90]
// Flat on top of each rib.
rib_flat = 0.4; // 0.1
// How far each detent bump on the lid's edge reaches into its groove in the
// wall.  0 leaves the detents out.
detent_height = 0.4; // 0.05
// Length of each detent arm.  A longer arm clicks more softly.
detent_arm_length = 28; // 0.5

/* [Test coupon] */
// Peg hole diameters to try, one per position counting from the closed end.
coupon_peg_hole_diameters = [1.85, 1.95, 2.05];

/* [Gridfinity base holes] */
refined_holes = true;
magnet_holes = false;
screw_holes = false;
crush_ribs = true;
chamfer_holes = true;
printable_hole_top = true;
only_corners = false;

/* [Hidden] */
$fa = 8;
$fs = 0.25;
eps = 0.01;
// How far cutters rise above the deck, so no cut leaves a coplanar skin.
cutter_overshoot = 1;
// With walls on, the body sits this far inside the library's lip wall so
// their outer faces never coincide.
outer_skin = 0.02;
peg_hole_fn = 24;
// Ghost dice take their color from their segment's index in the lane.
ghost_palette = ["gold", "deepskyblue", "orchid", "limegreen", "tomato", "white"];
// The coupon has one position per test diameter, and at least three so the
// slide test still has room.
coupon_positions = is_list(coupon_peg_hole_diameters)
  ? max(3, len(coupon_peg_hole_diameters))
  : 3;
// The library hard-codes 7mm per height unit rather than naming it.
gridfinity_unit_height = 7;
// The lid's leading end stays whole for this length, ahead of the cuts that
// free the detent arms.
lid_nose_length = 5;
// Width of the cuts that free each detent arm.  An arm bends into its cut as
// its bump rides the wall between grooves.
lid_cut_width = 0.8;
// Width of lid each detent arm keeps inboard of its beveled edge.
detent_arm_body = 1.5;
// Thinnest edge the lid may have.
lid_edge_min = 0.3;
// A detent groove is this much deeper than its bump, and the bump stops this
// far short of the groove's top when the lid lifts as far as it can.
detent_slack = 0.1;
// Shortest detent bump worth printing, and thinnest wall behind a groove.
detent_bump_min = 0.4;
detent_wall_min = 0.4;

// ===== Derived values ===== //

// Height of an untilted die's center above the V point (a = s / sqrt(2)).
// It is also the die's half-width at its widest point.
die_center_height = die_edge / sqrt(2);
// Center-to-center spacing of positions along a lane.
position_pitch = die_edge + position_slack;
peg_radius = peg_diameter / 2;
peg_keepout = peg_radius + peg_clearance;
grid_pitch = GRID_DIMENSIONS_MM.x;
grid_gap = GRID_DIMENSIONS_MM.x - BASE_TOP_DIMENSIONS.x;

// Tilted trough geometry, measured from the V point.  A seated die leans
// toward the shallow wall at -Y.
shallow_wall_angle = 45 - trough_tilt;
steep_wall_angle = 45 + trough_tilt;
rim_reach_shallow = trough_depth / tan(shallow_wall_angle);
rim_reach_steep = trough_depth / tan(steep_wall_angle);
// The die's cross-section corners as [y, z], starting at its bottom edge and
// going around through the +Y side.
die_corners = [
  [0, 0],
  [die_center_height * (cos(trough_tilt) - sin(trough_tilt)),
   die_center_height * (cos(trough_tilt) + sin(trough_tilt))],
  [-2 * die_center_height * sin(trough_tilt), 2 * die_center_height * cos(trough_tilt)],
  [-die_center_height * (cos(trough_tilt) + sin(trough_tilt)),
   die_center_height * (cos(trough_tilt) - sin(trough_tilt))]
];
die_reach_steep = die_corners[1][0];
die_reach_shallow = -die_corners[3][0];
die_top_height = die_corners[2][1];
// Deepest point of the relief slot, which tilts with the V.
relief_bottom = relief_depth * cos(trough_tilt) + relief_width / 2 * sin(trough_tilt);
// Length of each die face that rests on a wall.
contact_shallow = min(die_edge, trough_depth / sin(shallow_wall_angle));
contact_steep = min(die_edge, trough_depth / sin(steep_wall_angle));

// Lane pitch that keeps die_gap between dice in neighboring lanes.  Same-tilt
// dice are copies of each other shifted along Y, so the closest faces are
// parallel and their gap is pitch * sin(steep_wall_angle) - die_edge.
die_pitch = (die_edge + die_gap) / sin(steep_wall_angle);
// Lane pitch that keeps land_min of deck between neighboring troughs.
land_pitch = rim_reach_steep + rim_reach_shallow + land_min;

// Feet of a stacked bin sink this far below the lip's inner tip.  The feet
// and the lip both end in 45 degree chamfers, and the feet rest where those
// meet.
stack_foot_sink = BASE_PROFILE_MAX.x - BASE_PROFILE[2].x + BASE_PROFILE[2].y
  - STACKING_LIP_SIZE.x + STACKING_LIP_LINE[2].x - STACKING_LIP_LINE[2].y;
// Where the lip's 45 degree support meets the inside of the wall, relative to
// the lip's inner tip.  The support runs from STACKING_LIP[5] at the tip to
// STACKING_LIP[4] at the outside of the wall.
lip_overhang_drop = STACKING_LIP[5].y
  + (STACKING_LIP[4].y - STACKING_LIP[5].y)
    * (STACKING_LIP_SIZE.x - wall_thickness) / STACKING_LIP[4].x;

// Ribs sit between positions, so each one lengthens its row.
ribs = lid && rib_height > 0;
// Length of each sloped face along the lane.
rib_ramp = ribs ? rib_height / tan(rib_angle) : 0;
rib_length = ribs ? 2 * rib_ramp + rib_flat : 0;
row_pitch = position_pitch + rib_length;
// A die edge rounded to radius r sits lower than a sharp one by this much
// per unit of r, so it can lift that much further.
round_edge_drop = sqrt(2) - 1;
// How far the lip overhangs the inside of the wall.  The lid's ledges and
// beveled edges fit under that overhang, so they never narrow the opening.
lip_reach = STACKING_LIP_SIZE.x - wall_thickness;
// Height of the flat face at the lip's inner tip.
lip_land = -STACKING_LIP[5].y;
// Height of the lip's top above its inner tip.  The library rounds the lip's
// 45 degree top edge, which lowers the top from the profile's sharp point.
lip_peak = STACKING_LIP_SIZE.y - STACKING_LIP_FILLET_RADIUS * sqrt(2);
// How far the lid can lift off its ledges before its bevels meet the lip.
lid_lift = lid_clearance * sqrt(2);
// How far a sharp-edged die can lift under the lid: up to the lid, then as
// far as the lid itself lifts.
lid_die_lift = lid_dice_gap + lid_lift;
// The bare wall between the lid's ledge and the lip's support is this much
// shorter than the lid is thick.  The lid's upright edge faces that wall, and
// the detent grooves are cut into it.
lid_edge_loss = -(lid_top_gap + stack_foot_sink + lip_overhang_drop);
lid_wall_face = lid_thickness - lid_edge_loss;
detents = lid && detent_height > 0;
// Each detent bump stands this far out from the lid's edge, and is this tall.
// A lifted lid carries its bumps up with it, so they stop short of the lip's
// support by that lift.
detent_reach = lid_clearance + detent_height;
detent_bump_height = lid_wall_face - lid_lift - detent_slack;
detent_groove_depth = detent_height + detent_slack;
// Each detent bump's point, measured from the lid's leading edge.
detent_offset = lid_nose_length + lid_cut_width + detent_reach + 0.5;
// From the lid's leading edge at its last stop to where the +X corners start
// to round.  The last grooves need that much straight wall.
lid_engage_min = detent_offset + detent_groove_depth + 0.5;
// Thinnest lid whose upright edge reaches lid_edge_min and fits its bumps.
lid_thickness_min = lid_edge_loss
  + max(lid_edge_min + lid_clearance * tan(22.5),
        detent_height > 0 ? detent_bump_min + lid_lift + detent_slack : 0);

// ===== Record indices ===== //
// OpenSCAD has no records, so layouts are positional lists.

// Lane: [y, spans, scoop_x].  y is the V point, and scoop_x is where the
// lane's scoop starts.
LANE_Y = 0;
LANE_SPANS = 1;
LANE_SCOOP_X = 2;

// Span: one segment's [x0, x1, count].
SPAN_X0 = 0;
SPAN_X1 = 1;
SPAN_COUNT = 2;

// Peg hole: [x, y, diameter, k, is_parking].  Parking is position N+1.
HOLE_X = 0;
HOLE_Y = 1;
HOLE_DIAMETER = 2;
HOLE_K = 3;
HOLE_PARKING = 4;

// Body: [size_x, size_y, z_bottom, deck_z, lip_z, lid_z].  lip_z is the
// stacking lip's inner tip, or undef with no walls.  lid_z is the lid's
// underside, or undef with no lid.
BODY_SIZE_X = 0;
BODY_SIZE_Y = 1;
BODY_Z0 = 2;
BODY_DECK = 3;
BODY_LIP = 4;
BODY_LID = 5;

// Layout: [lanes, holes, units, body, length_needed, pitch_needed, pitch,
// width_needed, lid_stops].  units is [x, y, z] in Gridfinity units, with z
// undef when the walls set the height, or undef entirely for the coupon.
// lid_stops lists where the lid's leading edge rests: closed first, then one
// more row open at each stop.
LAYOUT_LANES = 0;
LAYOUT_HOLES = 1;
LAYOUT_UNITS = 2;
LAYOUT_BODY = 3;
LAYOUT_LENGTH_NEEDED = 4;
LAYOUT_PITCH_NEEDED = 5;
LAYOUT_PITCH = 6;
LAYOUT_WIDTH_NEEDED = 7;
LAYOUT_LID_STOPS = 8;

// ===== Generic helpers ===== //

function sum(v, i = 0) = i >= len(v) ? 0 : v[i] + sum(v, i + 1);
function sum_first(v, n) = n <= 0 ? 0 : v[n - 1] + sum_first(v, n - 1);
function all_true(v) = len([for (x = v) if (!x) 1]) == 0;
function is_whole_number(n) = is_num(n) && n == floor(n);

// ===== Layout ===== //

function outer_size(units) = units * grid_pitch - grid_gap;
function units_for(size) = ceil((size + grid_gap) / grid_pitch - 1e-9);

// Points of the die's cross-section at or above height h over the V point.
function die_points_above(h) = [
  for (i = [0 : 3])
    let (p = die_corners[i], q = die_corners[(i + 1) % 4])
    for (pt = concat(
           p[1] >= h ? [p] : [],
           (p[1] - h) * (q[1] - h) < 0 ? [p + (q - p) * (h - p[1]) / (q[1] - p[1])] : []))
      pt
];

// How far the die reaches from the V point toward `toward` (-1 for -Y, 1 for
// +Y), counting only the part at or above height h.
function die_reach_above(h, toward) =
  let (pts = die_points_above(h))
  len(pts) == 0 ? 0 : max([for (pt = pts) toward * pt[0]]);

// Spec "Bin length (Y units)", plus the room the stacking walls take.
// A segment of n positions has n - 1 ribs, so it is n rows less one rib long.
function lane_run_length(lane) =
  end_wall
  + sum(lane) * row_pitch - len(lane) * rib_length
  + (len(lane) - 1) * divider_width
  + scoop_length;

function segment_spans(lane, x_start) = [
  for (i = [0 : len(lane) - 1])
    let (x0 = x_start + sum_first(lane, i) * row_pitch
                + i * (divider_width - rib_length))
    [x0, x0 + lane[i] * row_pitch - rib_length, lane[i]]
];

// Spec "Along-lane layout (Y)".  Position k counts from 1 at the closed end.
function position_x(span, k) =
  span[SPAN_X0] + row_pitch * (k - 1) + position_pitch / 2;

// Same-index segments with the same count in adjacent lanes form a block, and
// a block's dividers must line up.  Returns [lane, lane, segment] for each
// block that does not.
function misaligned_blocks(records) =
  len(records) < 2 ? [] : [
    for (i = [0 : len(records) - 2])
      let (a = records[i][LANE_SPANS], b = records[i + 1][LANE_SPANS])
      for (j = [0 : min(len(a), len(b)) - 1])
        if (a[j][SPAN_COUNT] == b[j][SPAN_COUNT]
            && abs(a[j][SPAN_X0] - b[j][SPAN_X0]) > 1e-6)
          [i, i + 1, j]
  ];

function lanes_shape_ok(lanes) =
  is_list(lanes) && len(lanes) > 0
  && all_true([
    for (lane = lanes)
      is_list(lane) && len(lane) > 0
      && all_true([for (n = lane) is_whole_number(n) && n >= 1])
  ]);

function parameters_ok() =
  all_true([
    for (v = [die_edge, trough_depth, end_wall, divider_width, scoop_length,
              relief_width, floor_min, peg_diameter, peg_hole_diameter,
              peg_hole_depth, wall_thickness, lid_thickness, detent_arm_length])
      is_num(v) && v > 0
  ])
  && all_true([
    for (v = [lane_pitch, die_gap, position_slack, relief_depth, peg_clearance,
              land_min, peg_hole_min_wall, peg_stand, stack_dice_gap,
              lid_dice_gap, lid_top_gap, lid_clearance, rib_height, rib_flat,
              detent_height])
      is_num(v) && v >= 0
  ]);

// Validates the inputs, then computes the layout.  The inputs are checked
// first so later arithmetic never runs on malformed values.
function layout(lanes, with_pegs, coupon) =
  assert(parameters_ok(),
    "die, trough, end, relief, peg, wall, lid, and gap dimensions must be numbers, positive where a size is required")
  assert(is_bool(with_pegs) && is_bool(stacking_lip) && is_bool(lid)
         && is_bool(show_dice) && is_bool(show_stacked_bin) && is_bool(show_lid),
    "pegs, stacking_lip, lid, show_dice, show_stacked_bin, and show_lid must be true or false")
  assert(!lid || stacking_lip,
    "lid needs stacking_lip: the lid slides under the lip")
  assert(!lid || lip_reach >= 1,
    str("lid: wall_thickness ", wall_thickness, " leaves the lip overhanging the wall by ",
        lip_reach, "; the lid's edges need at least 1 to tuck under"))
  assert(!lid || lid_thickness >= lid_thickness_min - 1e-9,
    str("lid_thickness ", lid_thickness, " leaves too little upright edge below the lid's bevel",
        detent_height > 0 ? " for its detent bumps" : "", "; needs >= ", lid_thickness_min))
  assert(!detents || detent_reach <= lid_cut_width - 0.1 + 1e-9,
    str("detent_height ", detent_height, " plus lid_clearance ", lid_clearance,
        " is more than a detent arm can bend; together they may be at most ",
        lid_cut_width - 0.1))
  assert(!detents || wall_thickness - detent_groove_depth >= detent_wall_min - 1e-9,
    str("detent_height ", detent_height, " leaves ", wall_thickness - detent_groove_depth,
        " of wall behind each detent groove; needs >= ", detent_wall_min))
  assert(is_num(rib_angle) && rib_angle > 0 && rib_angle <= 90,
    str("rib_angle must be over 0 and at most 90, not ", rib_angle))
  assert(!ribs || rib_height >= lid_die_lift + 0.4,
    str("rib_height ", rib_height, " must be at least 0.4 over the ", lid_die_lift,
        " a die can lift under the lid, or the die could pass over a rib"))
  assert(!ribs || rib_length >= 0.4,
    str("ribs are ", rib_length, " long, too thin to print; raise rib_flat or lower rib_angle"))
  assert(lanes_shape_ok(lanes),
    str("lanes must be a non-empty list of non-empty lists of whole numbers >= 1, not ", lanes))
  assert(trough_tilt >= 0 && trough_tilt < 45,
    str("trough_tilt must be at least 0 and under 45 degrees, not ", trough_tilt))
  assert(!coupon || (is_list(coupon_peg_hole_diameters)
                     && len(coupon_peg_hole_diameters) >= 1
                     && all_true([for (d = coupon_peg_hole_diameters) is_num(d) && d > 0])),
    str("coupon_peg_hole_diameters must be a non-empty list of positive numbers, not ",
        coupon_peg_hole_diameters))
  layout_checked(lanes, with_pegs, coupon);

function layout_checked(lanes, with_pegs, coupon) =
  let (
    lane_count = len(lanes),
    walls = stacking_lip && !coupon,
    with_lid = lid && !coupon,
    wall_in = walls ? wall_thickness : 0,
    lip_in = max(wall_thickness, STACKING_LIP_SIZE.x),
    widest_hole = coupon ? max(coupon_peg_hole_diameters) : peg_hole_diameter,
    hole_half = widest_hole / 2 + peg_hole_min_wall,

    // Heights.  Spec "Vertical budget": the cut, plus the peg holes when there
    // are any, must leave floor_min of solid floor.  Without walls the deck
    // snaps up to a whole Gridfinity unit; with walls the dice set the height.
    z0 = coupon ? 0 : BASE_HEIGHT,
    deck_min = z0 + floor_min
      + max(relief_bottom + trough_depth, with_pegs ? peg_hole_depth : 0),
    units_z = coupon || walls ? undef : units_for_height(deck_min),
    deck = is_undef(units_z) ? deck_min : units_z * gridfinity_unit_height,
    apex_z = deck - trough_depth,
    dice_top_z = apex_z + die_top_height,
    // The lid slides between the dice and the feet of a stacked bin, so it
    // raises the lip by its own thickness and its two gaps.
    lid_z = with_lid ? dice_top_z + lid_dice_gap : undef,
    lip_z = !walls ? undef
      : with_lid ? lid_z + lid_thickness + lid_top_gap + stack_foot_sink
      : dice_top_z + stack_foot_sink + stack_dice_gap,
    // Lowest point of the lip support that hangs over the inside of the
    // wall, measured from the V point.
    overhang_h = walls && wall_thickness < STACKING_LIP_SIZE.x
      ? lip_z + lip_overhang_drop - apex_z
      : undef,
    // Lowest point of the lid's ledges, measured the same way.  The ledges
    // are as deep as the lip's overhang.
    ledge_h = with_lid ? lid_z - lip_reach - apex_z : undef,

    // Across Y.
    pitch_needed = lane_count < 2 ? 0 : max(die_pitch, land_pitch),
    pitch = lane_pitch > 0 ? lane_pitch : pitch_needed,
    // Pegs stand beside the last lane, clear of its dice and its rim.
    peg_offset = max(die_reach_steep + peg_keepout, rim_reach_steep + hole_half),
    need_minus = max(
      wall_in + rim_reach_shallow + land_min,
      wall_in + die_reach_shallow + (walls ? die_gap : 0),
      is_undef(overhang_h) ? 0 : lip_in + die_reach_above(overhang_h, -1) + die_gap,
      is_undef(ledge_h) ? 0 : lip_in + die_reach_above(ledge_h, -1) + die_gap
    ),
    need_plus = max(
      wall_in + (with_pegs
        ? peg_offset + hole_half
        : max(rim_reach_steep + land_min, die_reach_steep + (walls ? die_gap : 0))),
      is_undef(overhang_h) ? 0 : lip_in + die_reach_above(overhang_h, 1) + die_gap,
      is_undef(ledge_h) ? 0 : lip_in + die_reach_above(ledge_h, 1) + die_gap
    ),
    width_needed = need_minus + (lane_count - 1) * pitch + need_plus,
    units_y = coupon ? undef : units_for(width_needed),
    size_y = coupon ? width_needed : outer_size(units_y),

    // Along X.  The parking hole sits half a position past the last die.
    run = max([for (lane = lanes) lane_run_length(lane)]),
    peg_run = with_pegs && !coupon
      ? end_wall + row_pitch * lanes[0][0] + position_pitch / 2 + hole_half
      : 0,
    // At its last stop the lid leaves every row of the first lane open.  Its
    // detents must still be short of the +X corners there.
    lid_run = with_lid
      ? lane_run_length(lanes[0]) - scoop_length + rib_length / 2 + lid_engage_min
        + max(r_base - wall_thickness, 0)
      : 0,
    length_needed = 2 * wall_in + max(run, peg_run, lid_run),
    units_x = coupon ? undef : units_for(length_needed),
    size_x = coupon ? length_needed : outer_size(units_x),
    x_start = -size_x / 2 + wall_in + end_wall,

    // Lanes are centered as a group, with any spare width split evenly.
    y_first = -size_y / 2 + (size_y - width_needed) / 2 + need_minus,
    records = [
      for (i = [0 : lane_count - 1])
        let (spans = segment_spans(lanes[i], x_start))
        [y_first + i * pitch, spans, spans[len(spans) - 1][SPAN_X1]]
    ],
    peg_y = records[lane_count - 1][LANE_Y] + peg_offset,
    first_span = records[0][LANE_SPANS][0],
    n = first_span[SPAN_COUNT],
    // Spec "Peg holes": holes at positions 2 through N+1.  A peg in hole k
    // means rows k through N are dead; hole N+1 is "full strength" parking.
    // The coupon instead tries one diameter per position from 1.
    holes = !with_pegs ? []
      : coupon ? [
          for (k = [1 : len(coupon_peg_hole_diameters)])
            [position_x(first_span, k), peg_y, coupon_peg_hole_diameters[k - 1], k, false]
        ]
      : [
          for (k = [2 : n + 1])
            [position_x(first_span, k), peg_y, peg_hole_diameter, k, k == n + 1]
        ],
    misaligned = misaligned_blocks(records),
    uneven = [
      for (i = [0 : lane_count - 1])
        if (len(lanes[i]) != 1 || lanes[i][0] != lanes[0][0]) i
    ],
    // The lid's leading edge stops midway between rows of the first lane:
    // over a rib, over a divider, or just past the last row.  Closed comes
    // first, and each stop after it leaves one more row open.  The stops
    // follow the first lane even where another lane's rows do not line up.
    first_spans = records[0][LANE_SPANS],
    lid_stops = !with_lid ? [] : concat(
      [-size_x / 2 + wall_in + lid_clearance],
      [for (s = [0 : len(first_spans) - 1], k = [1 : first_spans[s][SPAN_COUNT]])
        let (span = first_spans[s],
             at_divider = k == span[SPAN_COUNT] && s < len(first_spans) - 1,
             gap = at_divider ? divider_width : rib_length)
        span[SPAN_X0] + (k - 1) * row_pitch + position_pitch + gap / 2]
    ),
    // With walls, a standing peg must stay under a stacked bin's feet, and
    // under the lip's overhang if it stands beneath it.  With a lid it must
    // stay under the lid, or under the lid's ledge if it stands beneath that.
    peg_under_lip = walls && with_pegs
      && peg_y + peg_radius > size_y / 2 - lip_in,
    peg_ceiling = !walls ? undef
      : with_lid ? (peg_under_lip ? lid_z - lip_reach : lid_z)
      : min(lip_z - stack_foot_sink, peg_under_lip ? lip_z + lip_overhang_drop : lip_z),
    peg_room = !walls ? undef : peg_ceiling - deck,
    peg_too_tall = walls && with_pegs && peg_stand > peg_room + 1e-9,
    // Longest detent arm that leaves the lid's trailing end whole for as long
    // as its nose.
    detent_arm_max = !with_lid ? undef
      : size_x - wall_in - lid_clearance - 2 * lid_nose_length - lid_cut_width
  )
  assert(lane_pitch == 0 || lane_count < 2 || lane_pitch >= die_pitch - 1e-9,
    str("die collision: lane_pitch ", lane_pitch, " leaves less than die_gap ", die_gap,
        " between dice in neighboring lanes; needs >= ", die_pitch))
  assert(lane_pitch == 0 || lane_count < 2 || lane_pitch >= land_pitch - 1e-9,
    str("ridge land: lane_pitch ", lane_pitch, " leaves less than land_min ", land_min,
        " of deck between troughs; needs >= ", land_pitch))
  assert(width_needed <= size_y + 1e-9,
    str("width: lanes, pegs, walls, and dice need ", width_needed, " but the body is ", size_y))
  assert(length_needed <= size_x + 1e-9,
    str("length: lanes need ", length_needed, " but the body is ", size_x))
  assert(!with_pegs || deck - peg_hole_depth >= z0 + floor_min - 1e-9,
    str("peg hole depth: ", peg_hole_depth, " leaves less than floor_min ", floor_min))
  assert(len(misaligned) == 0,
    str("block alignment: same-count segments in adjacent lanes must start at the same x;",
        " [lane, lane, segment] = ", misaligned))
  assert(!with_pegs || len(uneven) == 0,
    str("pegs need every lane to be one segment with the same count; lanes ", uneven,
        " differ from lane 0.  Set pegs=false for this layout"))
  assert(!peg_too_tall,
    str("peg too tall: peg_stand ", peg_stand, " would hit ",
        with_lid ? "the lid or its ledge" : "a stacked bin", "; pegs can stand ",
        peg_room, " above the deck"))
  assert(!with_lid || !detents || detent_arm_length <= detent_arm_max + 1e-9,
    str("detent_arm_length ", detent_arm_length, " would cut through this lid's trailing end;",
        " at most ", detent_arm_max))
  [records, holes,
   coupon ? undef : [units_x, units_y, units_z],
   [size_x, size_y, z0, deck, lip_z, lid_z],
   length_needed, pitch_needed, pitch, width_needed, lid_stops];

function units_for_height(height) = ceil(height / gridfinity_unit_height - 1e-9);

function base_hole_options() = bundle_hole_options(
  refined_hole = refined_holes,
  magnet_hole = magnet_holes,
  screw_hole = screw_holes,
  crush_ribs = crush_ribs,
  chamfer = chamfer_holes,
  supportless = printable_hole_top
);

// ===== Report ===== //

module report(L, title) {
  records = L[LAYOUT_LANES];
  units = L[LAYOUT_UNITS];
  body = L[LAYOUT_BODY];
  lane_count = len(records);
  pitch = L[LAYOUT_PITCH];
  lip_z = body[BODY_LIP];
  wall_in = is_undef(lip_z) ? 0 : wall_thickness;
  dice = sum([for (r = records) for (s = r[LANE_SPANS]) s[SPAN_COUNT]]);
  minus_land = records[0][LANE_Y] - rim_reach_shallow - (-body[BODY_SIZE_Y] / 2 + wall_in);
  apex_z = body[BODY_DECK] - trough_depth;
  echo(str(title, ": ", dice, " dice in ", lane_count, " lane(s)"));
  echo(str("trough tilt: ", trough_tilt, "; wall toward -Y ", shallow_wall_angle,
           ", wall toward +Y ", steep_wall_angle));
  echo(str("die top above deck: ", die_top_height - trough_depth));
  echo(str("die face on wall, -Y / +Y: ", contact_shallow, " / ", contact_steep,
           " of ", die_edge));
  if (lane_count > 1) {
    echo(str("lane pitch: ", pitch, lane_pitch == 0 ? ", automatic" : "",
             "; tightest allowed: ", L[LAYOUT_PITCH_NEEDED]));
    echo(str("deck between troughs: ", pitch - rim_reach_steep - rim_reach_shallow));
  }
  echo(str("deck beside the -Y lane: ", minus_land));
  echo(str("width needed across Y: ", L[LAYOUT_WIDTH_NEEDED]));
  echo(str("length needed along X: ", L[LAYOUT_LENGTH_NEEDED]));
  echo(str("outer size, x by y: ", body[BODY_SIZE_X], " x ", body[BODY_SIZE_Y]));
  if (!is_undef(units)) {
    echo(str("gridfinity units, x by y: ", units[0], " x ", units[1],
             is_undef(units[2]) ? "" : str(", ", units[2], " tall")));
  }
  echo(str("deck height: ", body[BODY_DECK]));
  echo(str("floor under relief: ", apex_z - relief_bottom - body[BODY_Z0]));
  echo(str("die tops: ", apex_z + die_top_height));
  if (!is_undef(lip_z)) {
    echo(str("stacking lip inner tip: ", lip_z));
    echo(str("a stacked bin's feet rest at ", lip_z - stack_foot_sink,
             ", which is ", stack_foot_sink, " below the lip tip"));
    echo(str("each bin adds ", lip_z - stack_foot_sink, " to a stack"));
    if (!is_undef(body[BODY_LID])) {
      stops = L[LAYOUT_LID_STOPS];
      lid_z = body[BODY_LID];
      echo(str("lid underside: ", lid_z, ", top: ", lid_z + lid_thickness));
      echo(str("lid length: ", body[BODY_SIZE_X] / 2 - stops[0], "; at its last stop ",
               body[BODY_SIZE_X] / 2 - stops[len(stops) - 1], " of it stays in the bin"));
      echo(str("lid height at its upstand: ", lip_z + lip_peak - lid_z,
               "; elsewhere ", lid_thickness));
      echo(str("lid stops, leading edge x, closed first: ", stops));
      if (detents) {
        echo(str("detent bumps: ", detent_bump_height, " tall, ", detent_height,
                 " into grooves that leave ", wall_thickness - detent_groove_depth,
                 " of wall"));
      } else {
        echo("NOTICE: detent_height is 0, so nothing holds the lid at a stop");
      }
      if (ribs) {
        echo(str("ribs: ", rib_height, " tall, ", rib_length, " long; row pitch ", row_pitch));
        echo(str("a sharp-edged die under the lid can lift ", lid_die_lift,
                 "; the ribs hold dice with edges rounded up to radius ",
                 (rib_height - lid_die_lift) / round_edge_drop));
      } else {
        echo("NOTICE: rib_height is 0, so tipping the bin can slide dice out from under the lid");
      }
    }
  } else if (!is_undef(units) && units[2] > 2) {
    echo(str("NOTICE: bin is ", units[2], " units tall; 2 units would leave a floor of ",
             2 * gridfinity_unit_height - trough_depth - relief_bottom - BASE_HEIGHT,
             ", under floor_min ", floor_min));
  }
}

// ===== Cutters ===== //

// Extrudes a 2D child along +X from x0 to x1.  The child's 2D X becomes Y and
// its 2D Y becomes Z, so profiles are drawn as a cut across the lane.
module along_x(x0, x1) {
  multmatrix([
    [0, 0, 1, x0],
    [1, 0, 0, 0],
    [0, 1, 0, 0],
    [0, 0, 0, 1]
  ])
    linear_extrude(height = x1 - x0)
      children();
}

// The 90 degree V across the lane, apex at the origin, shallow wall toward
// -Y.  With no tilt both walls are 45 degrees, as in spec
// "Die-in-V derivation".  The top edge stays level so the cut always clears
// the deck.
module v_profile() {
  h = trough_depth + cutter_overshoot;
  polygon([
    [0, 0],
    [-h / tan(shallow_wall_angle), h],
    [h / tan(steep_wall_angle), h]
  ]);
}

// Slot under the V point so the die's rounded edge never bottoms out and the
// faces carry the load.  Its top corners land on the V walls.  Spec
// "Relief channel".  It tilts with the V.
module relief_profile() {
  rotate(trough_tilt)
    translate([-relief_width / 2, -relief_depth])
      square([relief_width, relief_depth + relief_width / 2]);
}

// One segment's V and relief.  With ribs on, each position is cut on its own
// and a rib is left between neighbors.  The relief stops at each rib, so the
// rib stays solid underneath.
module segment_cut(span) {
  if (ribs) {
    for (k = [1 : span[SPAN_COUNT]]) {
      x_k = span[SPAN_X0] + (k - 1) * row_pitch;
      along_x(x_k, x_k + position_pitch) {
        v_profile();
        relief_profile();
      }
      if (k < span[SPAN_COUNT]) {
        rib_cut(x_k + position_pitch);
      }
    }
  } else {
    along_x(span[SPAN_X0], span[SPAN_X1]) {
      v_profile();
      relief_profile();
    }
  }
}

// A low rib across the lane, left by cutting the V shallower between two
// positions.  It slopes up at rib_angle from each position to a flat on top.
// Each slope gets its own hull because the cut over a rib is not convex.
module rib_cut(x0) {
  x1 = x0 + rib_length;
  hull() {
    along_x(x0 - eps, x0) v_profile();
    translate([0, 0, rib_height])
      along_x(x0 + rib_ramp, x0 + rib_ramp + eps) v_profile();
  }
  if (rib_flat > 0) {
    translate([0, 0, rib_height])
      along_x(x0 + rib_ramp, x1 - rib_ramp) v_profile();
  }
  hull() {
    translate([0, 0, rib_height])
      along_x(x1 - rib_ramp - eps, x1 - rib_ramp) v_profile();
    along_x(x1, x1 + eps) v_profile();
  }
}

// The V and relief union is not convex, so each gets its own hull.  The V's
// far end is raised to sit just above the deck, which ramps the floor up over
// scoop_length.  The relief's far end is a tiny cube at the deck point, so
// the relief shrinks with the V and never grooves the deck.
module scoop_cut(x0) {
  x1 = x0 + scoop_length;
  hull() {
    along_x(x0 - eps, x0) v_profile();
    translate([0, 0, trough_depth + eps])
      along_x(x1 - eps, x1) v_profile();
  }
  hull() {
    along_x(x0 - eps, x0) relief_profile();
    translate([x1, 0, trough_depth])
      cube(eps, center = true);
  }
}

module lane_cuts(lane, apex_z) {
  translate([0, lane[LANE_Y], apex_z]) {
    for (span = lane[LANE_SPANS]) {
      segment_cut(span);
    }
    scoop_cut(lane[LANE_SCOOP_X]);
  }
}

module peg_holes(holes, deck_z) {
  for (h = holes) {
    translate([h[HOLE_X], h[HOLE_Y], deck_z - peg_hole_depth])
      cylinder(d = h[HOLE_DIAMETER], h = peg_hole_depth + cutter_overshoot, $fn = peg_hole_fn);
  }
}

// ===== Bodies ===== //

module rounded_block(size_x, size_y, z0, z1, radius = r_base) {
  translate([0, 0, z0])
    linear_extrude(height = z1 - z0)
      if (radius > 0) {
        offset(r = radius)
          square([size_x - 2 * radius, size_y - 2 * radius], center = true);
      } else {
        square([size_x, size_y], center = true);
      }
}

// The solid deck minus every lane and peg hole.  extra_bottom extends the
// block down so it overlaps the Gridfinity feet.
module carved_body(L, extra_bottom = 0) {
  body = L[LAYOUT_BODY];
  skin = is_undef(body[BODY_LIP]) ? 0 : outer_skin;
  difference() {
    rounded_block(body[BODY_SIZE_X] - 2 * skin, body[BODY_SIZE_Y] - 2 * skin,
                  body[BODY_Z0] - extra_bottom, body[BODY_DECK], r_base - skin);
    for (lane = L[LAYOUT_LANES]) {
      lane_cuts(lane, body[BODY_DECK] - trough_depth);
    }
    peg_holes(L[LAYOUT_HOLES], body[BODY_DECK]);
  }
}

// Walls from the deck up to the stacking lip, then the library's lip on top.
// The library's lip wall also adds a thin outer skin from the base up.
module stacking_walls(L) {
  body = L[LAYOUT_BODY];
  units = L[LAYOUT_UNITS];
  lip_z = body[BODY_LIP];
  difference() {
    rounded_block(body[BODY_SIZE_X] - 2 * outer_skin, body[BODY_SIZE_Y] - 2 * outer_skin,
                  body[BODY_DECK] - eps, lip_z, r_base - outer_skin);
    rounded_block(body[BODY_SIZE_X] - 2 * wall_thickness, body[BODY_SIZE_Y] - 2 * wall_thickness,
                  body[BODY_DECK] - 2 * eps, lip_z + eps, max(r_base - wall_thickness, 0));
  }
  block_wall(units[0], units[1], grid_pitch)
    profile_wall(lip_z - BASE_HEIGHT);
}

// Feet, carved deck, and walls with the lip.
module bin_shell(L) {
  units = L[LAYOUT_UNITS];
  union() {
    gridfinityBase(
      [units[0], units[1]],
      hole_options = base_hole_options(),
      only_corners = only_corners,
      final_cut = false
    );
    // The overlap matters: the library's preview fix removes a thin slab
    // at BASE_HEIGHT, which would otherwise show a gap.
    carved_body(L, eps);
    if (!is_undef(L[LAYOUT_BODY][BODY_LIP])) {
      stacking_walls(L);
    }
  }
}

// Everything that prints in the bin.  A lid adds its opening, ledges, and
// detent grooves to the shell.  The opening is cut before the ledges go in,
// so its floor and the ledges' tops never share a face in a difference.
module bin_solid(L) {
  if (is_undef(L[LAYOUT_BODY][BODY_LID])) {
    bin_shell(L);
  } else {
    difference() {
      union() {
        difference() {
          bin_shell(L);
          lid_opening(L);
        }
        lid_ledges(L);
      }
      if (detents) {
        detent_grooves(L);
      }
    }
  }
}

// ===== Lid ===== //

// The cavity's outline at the lid, inset by `inset`.  The lid comes in from
// +X, so the outline runs out past that end of the bin.
module lid_outline(body, inset) {
  radius = max(r_base - wall_thickness - inset, 0);
  x0 = -body[BODY_SIZE_X] / 2 + wall_thickness + inset;
  x1 = body[BODY_SIZE_X] / 2 + r_base;
  half_y = body[BODY_SIZE_Y] / 2 - wall_thickness - inset;
  translate([x0 + radius, -half_y + radius])
    if (radius > 0) {
      offset(r = radius)
        square([x1 - x0 - 2 * radius, 2 * (half_y - radius)]);
    } else {
      square([x1 - x0, 2 * half_y]);
    }
}

module lid_slab(body, inset, z0, z1) {
  translate([0, 0, z0])
    linear_extrude(height = z1 - z0)
      lid_outline(body, inset);
}

// Heights of the lid's beveled edge as [edge_top, bevel_top].  The lip's
// support meets the wall at lip_z + lip_overhang_drop and rises 45 degrees to
// the lip's tip.  The lid's edge follows it, lid_clearance away: a short
// upright face up to edge_top, then the bevel up to bevel_top.
function lid_bevel(body) =
  let (bevel_z = body[BODY_LIP] + lip_overhang_drop)
  [bevel_z - lid_clearance * tan(22.5),
   bevel_z + lip_reach + lid_clearance * (1 - sqrt(2))];

// The lid where it sits when closed.  Its long edges and its leading end are
// beveled to tuck under the lip's support, which holds the lid down when the
// bin is turned over.  Its trailing end is flush with the outside of the bin
// and carries the piece of lip that the bin's open end leaves out.
module lid_solid(L) {
  body = L[LAYOUT_BODY];
  lid_z = body[BODY_LID];
  top_z = lid_z + lid_thickness;
  bevel = lid_bevel(body);
  tip_inset = lip_reach + lid_clearance;
  lead_x = L[LAYOUT_LID_STOPS][0];
  wall_y = body[BODY_SIZE_Y] / 2 - wall_thickness;
  difference() {
    intersection() {
      union() {
        hull() {
          lid_slab(body, lid_clearance, lid_z, bevel[0]);
          lid_slab(body, tip_inset, bevel[1] - eps, bevel[1]);
        }
        lid_slab(body, tip_inset, lid_z, top_z);
      }
      // Trims the trailing end to the bin's outline, rounded corners included.
      rounded_block(body[BODY_SIZE_X], body[BODY_SIZE_Y], lid_z - 1, top_z + 1);
    }
    if (detents) {
      for (side = [-1, 1]) {
        scale([1, side, 1])
          detent_arm_cut(lead_x, wall_y, lid_z);
      }
    }
  }
  lid_upstand(L);
  if (detents) {
    for (side = [-1, 1]) {
      scale([1, side, 1])
        translate([lead_x + detent_offset, wall_y - lid_clearance, lid_z])
          detent_wedge(detent_reach, detent_bump_height);
    }
  }
}

// The piece of stacking lip that the bin's open end leaves out, standing on
// the lid's trailing end.  It is cut from the library's own lip, so a bin
// stacked on top seats on it as on the rest.  It is also the handle to pull
// the lid by.
module lid_upstand(L) {
  body = L[LAYOUT_BODY];
  units = L[LAYOUT_UNITS];
  lip_z = body[BODY_LIP];
  top_z = body[BODY_LID] + lid_thickness;
  half_y = body[BODY_SIZE_Y] / 2 - wall_thickness - lip_reach - lid_clearance;
  // Without render() the preview draws lip from outside the box as well.
  render(convexity = 4)
    intersection() {
      block_wall(units[0], units[1], grid_pitch)
        profile_wall(lip_z - BASE_HEIGHT);
      translate([body[BODY_SIZE_X] / 2 - r_base + eps, -half_y, top_z - eps])
        cube([r_base + 1, 2 * half_y, lip_z - top_z + STACKING_LIP_SIZE.y + 1]);
    }
}

// The cuts that free one detent arm, on the +Y edge.  The arm is a strip of
// the lid's edge, fixed at its trailing end, with a bump on the outside of
// its free end.  The bump sits in a groove in the wall at each stop.  Between
// stops it rides the wall, which bends the arm in toward the long cut.
module detent_arm_cut(lead_x, wall_y, lid_z) {
  // The arm's inner face.
  arm_y = wall_y - lip_reach - lid_clearance - detent_arm_body;
  translate([lead_x + lid_nose_length, arm_y - lid_cut_width, lid_z - 1]) {
    cube([lid_cut_width + detent_arm_length, lid_cut_width, lid_thickness + 2]);
    cube([lid_cut_width, wall_y - arm_y + lid_cut_width + 1, lid_thickness + 2]);
  }
}

// A wedge standing on z = 0 and pointing along +Y, `reach` from its base to
// its point, with 45 degree flanks.  It is both the detent bump and, a little
// larger, the groove the bump sits in.
module detent_wedge(reach, height) {
  linear_extrude(height = height)
    polygon([[-reach - eps, -eps], [reach + eps, -eps], [0, reach]]);
}

// The ledges the lid slides on, one along each long wall.  They are as deep
// as the lip's overhang, so they never narrow the opening the dice leave by.
// A 45 degree corbel carries each one, so it prints without support.
module lid_ledges(L) {
  body = L[LAYOUT_BODY];
  lid_z = body[BODY_LID];
  wall_y = body[BODY_SIZE_Y] / 2 - wall_thickness;
  intersection() {
    for (side = [-1, 1]) {
      scale([1, side, 1])
        along_x(-body[BODY_SIZE_X] / 2 + wall_thickness - eps, body[BODY_SIZE_X] / 2)
          polygon([
            [wall_y + eps, lid_z],
            [wall_y - lip_reach, lid_z],
            [wall_y + eps, lid_z - lip_reach - eps]
          ]);
    }
    rounded_block(body[BODY_SIZE_X] - 2 * outer_skin, body[BODY_SIZE_Y] - 2 * outer_skin,
                  body[BODY_DECK], lid_z + eps, r_base - outer_skin);
  }
}

// The lid's way in: the cavity's cross-section from the lid up, carried
// straight out through the +X end from where the corners start to round.  The
// end wall below still closes the bin.  The corners keep their lip, and the
// lid's upstand fills the gap between them, so nothing has to bridge it.
module lid_opening(L) {
  body = L[LAYOUT_BODY];
  lid_z = body[BODY_LID];
  lip_z = body[BODY_LIP];
  bevel_z = lip_z + lip_overhang_drop;
  top_z = lip_z + STACKING_LIP_SIZE.y + 1;
  wall_y = body[BODY_SIZE_Y] / 2 - wall_thickness;
  tip_y = wall_y - lip_reach;
  along_x(body[BODY_SIZE_X] / 2 - r_base + eps, body[BODY_SIZE_X] / 2 + 1)
    polygon([
      [-wall_y, lid_z],
      [wall_y, lid_z],
      [wall_y, bevel_z],
      [tip_y, lip_z - lip_land],
      [tip_y, top_z],
      [-tip_y, top_z],
      [-tip_y, lip_z - lip_land],
      [-wall_y, bevel_z]
    ]);
}

// An upright groove in each long wall wherever a detent bump rests at a stop.
// It spans the bare wall between the ledge and the lip's support.
module detent_grooves(L) {
  body = L[LAYOUT_BODY];
  wall_y = body[BODY_SIZE_Y] / 2 - wall_thickness;
  for (stop = L[LAYOUT_LID_STOPS], side = [-1, 1]) {
    scale([1, side, 1])
      translate([stop + detent_offset, wall_y, body[BODY_LID]])
        detent_wedge(detent_groove_depth, lid_wall_face);
  }
}

// The lid slid out to leave open_rows rows uncovered.
module lid_at(L, open_rows) {
  stops = L[LAYOUT_LID_STOPS];
  assert(is_whole_number(open_rows) && open_rows >= 0 && open_rows < len(stops),
    str("lid_open_rows must be a whole number from 0 to ", len(stops) - 1, ", not ", open_rows));
  translate([stops[open_rows] - stops[0], 0, 0])
    lid_solid(L);
}

// ===== Ghosts (preview only) ===== //

module ghost_dice(L) {
  apex_z = L[LAYOUT_BODY][BODY_DECK] - trough_depth;
  for (lane = L[LAYOUT_LANES]) {
    spans = lane[LANE_SPANS];
    for (s = [0 : len(spans) - 1]) {
      span = spans[s];
      for (k = [1 : span[SPAN_COUNT]]) {
        color(ghost_palette[s % len(ghost_palette)], 0.9)
          translate([
            position_x(span, k),
            lane[LANE_Y] - die_center_height * sin(trough_tilt),
            apex_z + die_center_height * cos(trough_tilt)
          ])
            rotate([45 + trough_tilt, 0, 0])
              cube(die_edge, center = true);
      }
    }
  }
}

module ghost_pegs(L) {
  deck_z = L[LAYOUT_BODY][BODY_DECK];
  for (h = L[LAYOUT_HOLES]) {
    if (h[HOLE_PARKING]) {
      color("orangered")
        translate([h[HOLE_X], h[HOLE_Y], deck_z - peg_hole_depth])
          cylinder(d = peg_diameter, h = peg_hole_depth + peg_stand, $fn = peg_hole_fn);
    }
  }
}

// Feet of a bin stacked on top, at the height they would rest.
module stacked_feet(L) {
  units = L[LAYOUT_UNITS];
  translate([0, 0, L[LAYOUT_BODY][BODY_LIP] - stack_foot_sink])
    gridfinityBase([units[0], units[1]], hole_options = bundle_hole_options());
}

// ===== Entry points ===== //

module dice_bin(lanes, pegs) {
  L = layout(lanes, pegs, false);
  report(L, "dice bin");
  color("lightsteelblue")
    bin_solid(L);
  if (show_dice && $preview) {
    ghost_dice(L);
    ghost_pegs(L);
  }
  if (show_stacked_bin && $preview && !is_undef(L[LAYOUT_BODY][BODY_LIP])) {
    color("plum", 0.5)
      stacked_feet(L);
  }
  if (show_lid && $preview && !is_undef(L[LAYOUT_BODY][BODY_LID])) {
    color("seagreen", 0.85)
      lid_at(L, lid_open_rows);
  }
}

// The lid for the bin that the same lanes and pegs describe, set on the bed
// the way up it sits in the bin.  Nothing on it overhangs that way up.
module lid_part(lanes, pegs) {
  assert(lid, "mode=\"lid\" needs lid=true, so the lid matches the bin it is printed for");
  L = layout(lanes, pegs, false);
  report(L, "lid");
  color("seagreen")
    translate([0, 0, -L[LAYOUT_BODY][BODY_LID]])
      lid_solid(L);
}

// Spec "Test coupon (print first)": a flat block with no Gridfinity base, two
// lanes, and one peg hole per test diameter.  The closed end and the scoop
// end make the coupon asymmetric, so hole k counting from the closed end
// always uses the k-th diameter.  No marks are needed, and any number of
// diameters fits.
module test_coupon() {
  L = layout([for (i = [1 : 2]) [coupon_positions]], true, true);
  report(L, "test coupon");
  echo(str("peg hole diameters from the closed end: ", coupon_peg_hole_diameters));
  color("lightsteelblue")
    carved_body(L);
  if (show_dice && $preview) {
    ghost_dice(L);
  }
}

module outline(width = 0.15) {
  difference() {
    children();
    offset(delta = -width) children();
  }
}

// Turns the plane x = x_k into the XY plane, with Y across and Z up.
module section_frame(x_k) {
  multmatrix([
    [0, 1, 0, 0],
    [0, 0, 1, 0],
    [1, 0, 0, -x_k],
    [0, 0, 0, 1]
  ])
    children();
}

// Spec "Renders to inspect": a cut across the lanes at position k of the
// first lane, with ghost dice, pegs, and a stacked bin's feet drawn over it.
// Shapes are thin slabs stacked in Z so overlays never z-fight; view from the
// top.
module section_view(lanes, pegs) {
  L = layout(lanes, pegs, false);
  body = L[LAYOUT_BODY];
  first_span = L[LAYOUT_LANES][0][LANE_SPANS][0];
  x_k = position_x(first_span, section_position);
  apex_z = body[BODY_DECK] - trough_depth;
  assert(is_whole_number(section_position) && section_position >= 1
         && section_position <= first_span[SPAN_COUNT] + 1,
    str("section_position must be a whole number from 1 to ", first_span[SPAN_COUNT] + 1));
  report(L, str("section at position ", section_position, ", x = ", x_k));

  color("lightgray")
    linear_extrude(height = 0.1)
      projection(cut = true)
        section_frame(x_k)
          bin_solid(L);

  if (show_lid && !is_undef(body[BODY_LID])) {
    color("seagreen")
      linear_extrude(height = 0.2)
        projection(cut = true)
          section_frame(x_k)
            lid_at(L, lid_open_rows);
  }

  // Ghost dice at positions whose centers lie on the section plane.
  color("deepskyblue")
    linear_extrude(height = 0.3)
      for (lane = L[LAYOUT_LANES]) {
        for (span = lane[LANE_SPANS]) {
          for (k = [1 : span[SPAN_COUNT]]) {
            if (abs(position_x(span, k) - x_k) < 1e-3) {
              outline()
                translate([
                  lane[LANE_Y] - die_center_height * sin(trough_tilt),
                  apex_z + die_center_height * cos(trough_tilt)
                ])
                  rotate(45 + trough_tilt)
                    square(die_edge, center = true);
            }
          }
        }
      }

  // Pegs standing in holes on this plane, with their clearance band.
  for (h = L[LAYOUT_HOLES]) {
    if (abs(h[HOLE_X] - x_k) < 1e-3) {
      color("orangered")
        linear_extrude(height = 0.4)
          outline()
            translate([h[HOLE_Y] - peg_radius, body[BODY_DECK] - peg_hole_depth])
              square([peg_diameter, peg_hole_depth + peg_stand]);
      color("orange")
        linear_extrude(height = 0.35)
          outline()
            translate([h[HOLE_Y] - peg_keepout, body[BODY_DECK]])
              square([2 * peg_keepout, peg_stand]);
    }
  }

  if (!is_undef(body[BODY_LIP])) {
    color("purple")
      linear_extrude(height = 0.45)
        outline(0.2)
          projection(cut = true)
            section_frame(x_k)
              stacked_feet(L);
  }
}

// ===== Render ===== //

if (mode == "bin") {
  dice_bin(lanes, pegs);
} else if (mode == "lid") {
  lid_part(lanes, pegs);
} else if (mode == "coupon") {
  test_coupon();
} else if (mode == "section") {
  section_view(lanes, pegs);
} else {
  assert(false, str("mode must be \"bin\", \"lid\", \"coupon\", or \"section\", not ", mode));
}
