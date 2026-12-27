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
// Command line.  --D defines a variable and --o names the output file.
//
//   openscad --hardwarnings --D 'lanes=[[10],[10]]' --o out/2x10.stl dice-staging-bins.scad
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

/* [Mode] */
// What to render.
mode = "bin"; // [bin, coupon, section]
// Preview only: show ghost dice and parked pegs.
show_dice = false;
// Preview only: show the feet of a bin stacked on top.
show_stacked_bin = false;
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
stack_dice_gap = 0; // 0.05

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

// Body: [size_x, size_y, z_bottom, deck_z, lip_z].  lip_z is the stacking
// lip's inner tip, or undef with no walls.
BODY_SIZE_X = 0;
BODY_SIZE_Y = 1;
BODY_Z0 = 2;
BODY_DECK = 3;
BODY_LIP = 4;

// Layout: [lanes, holes, units, body, length_needed, pitch_needed, pitch,
// width_needed].  units is [x, y, z] in Gridfinity units, with z undef when
// the walls set the height, or undef entirely for the coupon.
LAYOUT_LANES = 0;
LAYOUT_HOLES = 1;
LAYOUT_UNITS = 2;
LAYOUT_BODY = 3;
LAYOUT_LENGTH_NEEDED = 4;
LAYOUT_PITCH_NEEDED = 5;
LAYOUT_PITCH = 6;
LAYOUT_WIDTH_NEEDED = 7;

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
function lane_run_length(lane) =
  end_wall
  + sum(lane) * position_pitch
  + (len(lane) - 1) * divider_width
  + scoop_length;

function segment_spans(lane, x_start) = [
  for (i = [0 : len(lane) - 1])
    let (x0 = x_start + sum_first(lane, i) * position_pitch + i * divider_width)
    [x0, x0 + lane[i] * position_pitch, lane[i]]
];

// Spec "Along-lane layout (Y)".  Position k counts from 1 at the closed end.
function position_x(span, k) = span[SPAN_X0] + position_pitch * (k - 0.5);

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
              peg_hole_depth, wall_thickness])
      is_num(v) && v > 0
  ])
  && all_true([
    for (v = [lane_pitch, die_gap, position_slack, relief_depth, peg_clearance,
              land_min, peg_hole_min_wall, peg_stand, stack_dice_gap])
      is_num(v) && v >= 0
  ]);

// Validates the inputs, then computes the layout.  The inputs are checked
// first so later arithmetic never runs on malformed values.
function layout(lanes, with_pegs, coupon) =
  assert(parameters_ok(),
    "die, trough, end, relief, peg, wall, and gap dimensions must be numbers, positive where a size is required")
  assert(is_bool(with_pegs) && is_bool(stacking_lip) && is_bool(show_dice)
         && is_bool(show_stacked_bin),
    "pegs, stacking_lip, show_dice, and show_stacked_bin must be true or false")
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
    lip_z = walls ? dice_top_z + stack_foot_sink + stack_dice_gap : undef,
    // Lowest point of the lip support that hangs over the inside of the
    // wall, measured from the V point.
    overhang_h = walls && wall_thickness < STACKING_LIP_SIZE.x
      ? lip_z + lip_overhang_drop - apex_z
      : undef,

    // Across Y.
    pitch_needed = lane_count < 2 ? 0 : max(die_pitch, land_pitch),
    pitch = lane_pitch > 0 ? lane_pitch : pitch_needed,
    // Pegs stand beside the last lane, clear of its dice and its rim.
    peg_offset = max(die_reach_steep + peg_keepout, rim_reach_steep + hole_half),
    need_minus = max(
      wall_in + rim_reach_shallow + land_min,
      wall_in + die_reach_shallow + (walls ? die_gap : 0),
      is_undef(overhang_h) ? 0 : lip_in + die_reach_above(overhang_h, -1) + die_gap
    ),
    need_plus = max(
      wall_in + (with_pegs
        ? peg_offset + hole_half
        : max(rim_reach_steep + land_min, die_reach_steep + (walls ? die_gap : 0))),
      is_undef(overhang_h) ? 0 : lip_in + die_reach_above(overhang_h, 1) + die_gap
    ),
    width_needed = need_minus + (lane_count - 1) * pitch + need_plus,
    units_y = coupon ? undef : units_for(width_needed),
    size_y = coupon ? width_needed : outer_size(units_y),

    // Along X.  The parking hole sits half a position past the last die.
    run = max([for (lane = lanes) lane_run_length(lane)]),
    peg_run = with_pegs && !coupon
      ? end_wall + position_pitch * (lanes[0][0] + 0.5) + hole_half
      : 0,
    length_needed = 2 * wall_in + max(run, peg_run),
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
    // With walls, a standing peg must stay under a stacked bin's feet, and
    // under the lip's overhang if it stands beneath it.
    peg_under_lip = walls && with_pegs
      && peg_y + peg_radius > size_y / 2 - lip_in,
    peg_room = !walls ? undef
      : min(lip_z - stack_foot_sink, peg_under_lip ? lip_z + lip_overhang_drop : lip_z) - deck,
    peg_too_tall = walls && with_pegs && peg_stand > peg_room + 1e-9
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
    str("peg too tall: peg_stand ", peg_stand, " would hit a stacked bin; pegs can stand ",
        peg_room, " above the deck"))
  [records, holes,
   coupon ? undef : [units_x, units_y, units_z],
   [size_x, size_y, z0, deck, lip_z],
   length_needed, pitch_needed, pitch, width_needed];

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

module segment_cut(x0, x1) {
  along_x(x0, x1) {
    v_profile();
    relief_profile();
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
      segment_cut(span[SPAN_X0], span[SPAN_X1]);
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

// Everything that prints: feet, carved deck, and walls with the lip.
module bin_solid(L) {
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
} else if (mode == "coupon") {
  test_coupon();
} else if (mode == "section") {
  section_view(lanes, pegs);
} else {
  assert(false, str("mode must be \"bin\", \"coupon\", or \"section\", not ", mode));
}
